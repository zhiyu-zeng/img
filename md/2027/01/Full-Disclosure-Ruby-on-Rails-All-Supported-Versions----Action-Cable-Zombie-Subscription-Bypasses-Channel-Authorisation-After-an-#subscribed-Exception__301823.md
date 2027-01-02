---
title: "Full Disclosure: Ruby on Rails All Supported Versions -- Action Cable Zombie Subscription Bypasses Channel Authorisation After an #subscribed Exception"
source: https://seclists.org/fulldisclosure/2027/Jan/7
source_host: seclists.org
clip_date: 2027-01-03T00:13:52+08:00
trace_id: 03089885-3c31-41f8-a415-cf4e8431db49
content_hash: 2033d5785ee847e23a32ec70fc40317bc12191723a09e7976a0e9bb62d67d3b6
status: synced
tags: []
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44975244-d011-8124-87cf-c822a2f87090
ioc: null
---

## Full Disclosure mailing list archives

## Ruby on Rails All Supported Versions -- Action Cable Zombie Subscription Bypasses Channel Authorisation After an #subscribed Exception

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Thu, 31 Dec 2026 17:32:18 +0000  

* * *

````swift
Ruby on Rails -- versions <=8.1.4.1, <=8.0.5, <=7.2.4 -- registers a newly constructed Action Cable channel 
subscription in `ActionCable::Connection::Subscriptions#add`'s dispatch table one statement before calling 
`ActionCable::Channel::Base#subscribe_to_channel`.  As a result, if an exception is raised inside of the channel's 
`#subscribed` callback -- such as the common CanCanCan `authorize!` or Pundit `authorize` idiom, used instead of the 
framework's own non-raising `#reject` -- it propagates past `ActiveSupport::Rescuable#rescue_with_handler` -- which 
returns `nil` silently whenever no application-level `rescue_from` matches, and even when one does match lacks any 
reference to the failed subscription -- without the just-written registration ever being rolled back without the 
just-written registration ever being rolled back.  This leaves the channel instance fully registered and dispatchable 
to subsequent `"message"` commands, even though neither a subscription confirmation nor a rejection was ever 
transmitted to the client.

While double-checking the Rails issues tracking list to ensure that this wasn't previously found, it was noted that 
`rails/rails#51855` (filed May 2024) raised the general matter of an uncaught `#subscribed` exception as a developer 
complaint (which proves the likelihood of such a setup is greater than zero), noting that developers expect 
`rescue_from` on a `Channel` subclass to catch authorisation failures in `#subscribed` and reject the subscription, 
only to be told that `Channel::Base` intentionally applies `rescue_from` only to public action methods rather than 
lifecycle callbacks such as `#subscribed`.  The issue was subsequently closed as stale by rails-bot in August 2024 
without any notes or recognition of the ensuing security implications -- that an uncaught exception in `#subscribed` 
leaves the channel registered and dispatchable.  As a result, the authorisation bypass has yet to be triaged, fixed, or 
otherwise addressed.

Impact
A client that opens a raw WebSocket connection directly to the Action Cable endpoint -- bypassing the protections the 
official JavaScript consumer applies on top of the wire protocol, such as withholding further commands for an 
identifier until it has received either a confirmation or a rejection message -- can send a "subscribe" command whose 
target channel performs its authorisation check inside `#subscribed` using an idiom that raises rather than calls 
`#reject`, for example `authorize! :read, @room` (CanCanCan) or `authorize @room, policy_class: RoomPolicy` (Pundit), 
against a resource that the client is not entitled to access.  Rails' and both gems' own setup guidance wires 
`rescue_from` into `ApplicationController`; because an Action Cable connection is not an `ActionController` subclass, 
applications very commonly lack an equivalent `rescue_from` `CanCan::AccessDenied` or `rescue_from` 
`Pundit::NotAuthorizedError` registered on `ApplicationCable::Connection`.  Furthermore, unlike 
`Channel::Base#dispatch_action`, `Channel::Base#subscribe_to_channel` does not wrap `run_callbacks :subscribe` in 
`rescue_with_handler`, meaning that even a `rescue_from` handler defined on `ApplicationCable::Channel` or the channel 
subclass itself is bypassed.  `ActiveSupport::Rescuable#rescue_with_handler` on the connection then returns `nil`, and 
`Subscriptions#execute_command`'s own `rescue Exception => e` clause only logs the failure and returns -- it does not 
re-raise, despite `Rescuable#rescue_with_handler`'s own documentation explicitly warning callers to re-raise unhandled 
exceptions if propagation is expected.  (Even where an application does define a matching `rescue_from` on 
`ApplicationCable::Connection`, Connection lacks a reference to the half-initialised subscription object, so the entry 
still remains in `@subscriptions` unless the handler manually locates and removes it.)

Testing shows that a subsequent `"message"` command dispatches the channel's privileged action and transmits its result 
to the attacker, with the server's own list of registered identifiers still carrying the allegedly failed subscription 
after the `#subscribed` exception, and with zero messages of any kind -- confirmation, rejection, or otherwise -- 
having been transmitted to the client up to that point.  Similarly, if the channel opens a broadcast stream via 
`stream_from` or `stream_for` prior to raising, that stream remains active and delivers server-side broadcasts to the 
unauthorised subscriber.  This directly defeats the authorisation model that `ActionCable::Channel::Base`'s own 
documentation describes: "[a] channel can reject a subscription request in the #subscribed callback by invoking the 
#reject method."  That documented contract assumes `#subscribed` either completes normally or calls `#reject` -- it 
lacks a provision for the third outcome of raising, which is what the CanCanCan and Pundit authorisation idioms produce 
by design.

Example
The issue is the combination of three call sites that, from a cursory glance, may appear reasonable -- 
`Subscriptions#add`'s registration ordering, `Subscriptions#execute_command`'s rescue clause, and 
`Channel::Base#perform_action`'s dispatch gate -- but, since the latter merely consults whether `#reject` was 
explicitly called and has no way of knowing whether `#subscribed` ever finished, leaves an important edge case 
unaccounted for, causing what amounts to default "open" behaviour (in the sense that no rollback occurs).  Importantly, 
`subscribe_to_channel` is the only place that can mark a subscription rejected, and it only does so by running the 
`#subscribed` callback to completion and then checking `#reject`'s flag.  `perform_action`'s gate, 
`processable_action?`, consults the same flag and nothing else, so an interrupted `#subscribed` looks identical to a 
`#subscribed` that simply never called `#reject`.  `ActiveSupport::Rescuable`, included into both `Connection::Base` 
and `Channel::Base`, documents its own return-nil-on-no-match behaviour and tells callers to re-raise if they need the 
exception to keep propagating.  `Channel::Base#dispatch_action` (used for ordinary channel actions, not for 
subscribing) follows that advice to delegate unhandled exceptions up to `Subscriptions#execute_command`, whereas 
`Subscriptions#execute_command` swallows them without rolling back failed subscriptions.

```ruby
def execute_command(data)
  case data["command"]
  when "subscribe"   then add data
  when "unsubscribe" then remove data
  when "message"     then perform_action data
  else
    logger.error "Received unrecognized command in #{data.inspect}"
  end
rescue Exception => e
  @connection.rescue_with_handler(e)
  logger.error "Could not execute command from (#{data.inspect}) [#{e.class} - #{e.message}]: 
#{e.backtrace.first(5).join(" | ")}"
end

def add(data)
  id_key = data["identifier"]
  id_options = ActiveSupport::JSON.decode(id_key).with_indifferent_access

  return if subscriptions.key?(id_key)

  subscription_klass = id_options[:channel].safe_constantize

  if subscription_klass && ActionCable::Channel::Base > subscription_klass
    subscription = subscription_klass.new(connection, id_key, id_options)
    subscriptions[id_key] = subscription
    subscription.subscribe_to_channel
  else
    logger.error "Subscription class not found: #{id_options[:channel].inspect}"
  end
end
```
Code snippet from `actioncable/lib/action_cable/connection/subscriptions.rb`, lines 20-48, showing the registration 
happening before the possibly-raising `subscription.subscribe_to_channel` call, while `execute_command`'s own `rescue 
Exception => e` calls `rescue_with_handler` without checking its return value or re-raising, so the exception from 
`subscription.subscribe_to_channel` is swallowed and the registration left standing

```ruby
# This method is called after subscription has been added to the connection and
# confirms or rejects the subscription.
def subscribe_to_channel
  run_callbacks :subscribe do
    subscribed
  end

  reject_subscription if subscription_rejected?
  ensure_confirmation_sent
end
```
Snippet from `actioncable/lib/action_cable/channel/base.rb`, lines 200-207, showing `subscribe_to_channel`

```ruby
def processable_action?(action)
  self.class.action_methods.include?(action.to_s) unless subscription_rejected?
end
```
Code from `actioncable/lib/action_cable/channel/base.rb`, lines 291-293, showing the `subscription_rejected?`, which is 
defined a few lines above as `@reject_subscription` and set only by an explicit call to `#reject`, as the entire 
dispatch gate -- it is `nil`, not rejected, for a subscription whose `#subscribed` callback raised rather than called 
`#reject`

```ruby
# Matches an exception to a handler based on the exception class.
#
# If no handler matches the exception, check for a handler matching the
# (optional) +exception.cause+. If no handler matches the exception or its
# cause, this returns +nil+, so you can deal with unhandled exceptions.
# Be sure to re-raise unhandled exceptions if this is what you expect.
#
#     begin
#       # ...
#     rescue => exception
#       rescue_with_handler(exception) || raise
#     end
#
# Returns the exception if it was handled and +nil+ if it was not.
def rescue_with_handler(exception, object: self, visited_exceptions: [])
  visited_exceptions << exception

  if handler = handler_for_rescue(exception, object: object)
    handler.call exception
    exception
  elsif exception
    if visited_exceptions.include?(exception.cause)
      nil
    else
      rescue_with_handler(exception.cause, object: object, visited_exceptions: visited_exceptions)
    end
  end
end
```
Code snippet from `activesupport/lib/active_support/rescuable.rb`, showing the module's own documented contract that 
`Subscriptions#execute_command` does not follow

Dynamic Testing
The following shows our minimal, dependency-light test harness that leverages the full 
`ActionCable::Connection::Subscriptions` and `ActionCable::Channel::Base` classes -- no method body is stubbed or 
monkey-patched -- and drives them with a double that stands in only for the parts of `ActionCable::Connection::Base` 
that would otherwise require a live WebSocket (`logger`/`identifiers`/`config`/`transmit`), as well as a 
`#rescue_with_handler` that unconditionally returns `nil`, reproducing what the real `ActiveSupport::Rescuable` 
implementation does when an application has not registered a matching `rescue_from`.  A `GuardedChannel` test channel 
raises from `#subscribed` -- standing in for a raising `authorize!`/`authorize` call -- and defines a `#leak` action 
that sets a flag and transmits a payload if it is ever actually dispatched.

```ruby
#!/usr/bin/env ruby
# frozen_string_literal: true
#
# Minimal, dependency-light harness that exercises the real
# ActionCable::Connection::Subscriptions#add / #execute_command and
# ActionCable::Channel::Base#subscribe_to_channel code paths against a
# double standing in only for the parts of ActionCable::Connection::Base
# that would otherwise require a live WebSocket.
#
# Usage: ruby i_dont_want_zombies_on_my_lawn.rb <path-to-rails-checkout>

require "logger"
require "json"

RAILS_ROOT = ARGV[0] or abort "usage: #{$0} <rails-checkout-root>"

$LOAD_PATH.unshift(File.join(RAILS_ROOT, "activesupport", "lib"))
$LOAD_PATH.unshift(File.join(RAILS_ROOT, "actioncable", "lib"))

require "active_support"
require "active_support/core_ext/object/blank"
require "active_support/rescuable"
require "active_support/callbacks"
require "active_support/core_ext/hash/indifferent_access"
require "action_cable/channel/callbacks"
require "action_cable/channel/periodic_timers"
require "action_cable/channel/naming"
require "action_cable/channel/broadcasting"
require "action_cable/channel/streams"
require "action_cable/channel/base"
require "action_cable/connection/subscriptions"

class FakeLogger < Logger
  def initialize
    super($stdout)
    self.level = Logger::INFO
  end
end

FakeConfig = Struct.new(:filter_parameters) do
  def filter_parameters; []; end
end

# Stands in for ActionCable::Connection::Base.  Only the surface Subscriptions
# and Channel::Base call on `connection` during #add/#execute_command
# is implemented here and #rescue_with_handler deliberately mimics "no
# rescue_from matched" by returning nil without raising, exactly as
# ActiveSupport::Rescuable does when no application-level handler applies.
class FakeConnection
  attr_reader :logger, :config, :transmitted

  def initialize
    @logger = FakeLogger.new
    @config = FakeConfig.new([])
    @transmitted = []
  end

  def identifiers
    []
  end

  def transmit(payload)
    @transmitted << payload
  end

  # Real ActiveSupport::Rescuable#rescue_with_handler returns nil when no
  # handler matches, unconditionally standing in for a Connection subclass
  # without a rescue_from registered for the authorization gem's exception class.
  def rescue_with_handler(_exception)
    nil
  end
end

$privileged_action_ran = false

# Stands in for the common CanCanCan/Pundit idiom -- raise the flag of surrender!
class AuthFailure < StandardError; end

class GuardedChannel < ActionCable::Channel::Base
  def subscribed
    raise AuthFailure, "not authorized for this room"
  end

  def leak(_data = nil)
    $privileged_action_ran = true
    transmit({ secret: "classified room contents" })
  end
end

connection = FakeConnection.new
subscriptions = ActionCable::Connection::Subscriptions.new(connection)

identifier = JSON.generate(channel: "GuardedChannel")

puts "== step 1: attacker sends a \"subscribe\" command for GuardedChannel =="
subscriptions.execute_command("command" => "subscribe", "identifier" => identifier)
puts "registered identifiers after subscribe attempt: #{subscriptions.identifiers.inspect}"
puts "messages transmitted to the client so far: #{connection.transmitted.inspect}"

puts
puts "== step 2: attacker sends a \"message\" command invoking the privileged #leak action =="
subscriptions.execute_command("command" => "message", "identifier" => identifier, "data" => JSON.generate(action: 
"leak"))

puts
puts "privileged action executed despite #subscribed raising: #{$privileged_action_ran}"
puts "messages transmitted to the client in total: #{connection.transmitted.inspect}"

if $privileged_action_ran
  puts
  puts "ZOMBIE SUBSCRIPTION CONFIRMED: the channel stayed registered and dispatchable"
  puts "after its #subscribed callback raised, with no confirmation or rejection ever sent."
  exit 1
else
  puts
  puts "NOT a zombie subscription: the channel was not dispatchable after #subscribed raised."
  exit 0
end
```
A sample script that can be used to demonstrate the issue

```text
== step 1: attacker sends a "subscribe" command for GuardedChannel ==
E, [2026-12-28T21:48:02.978138 #547416] ERROR -- : Could not execute command from ({"command"=>"subscribe", 
"identifier"=>"{\"channel\":\"GuardedChannel\"}"}) [AuthFailure - not authorized for this room]: 
i_dont_want_zombies_on_my_lawn.rb:87:in `subscribed' | 
/opt/rails-review/rails-8.1.4.1/actioncable/lib/action_cable/channel/base.rb:202:in `block in subscribe_to_channel' | 
/opt/rails-review/rails-8.1.4.1/activesupport/lib/active_support/callbacks.rb:110:in `run_callbacks' | 
/opt/rails-review/rails-8.1.4.1/actioncable/lib/action_cable/channel/base.rb:201:in `subscribe_to_channel' | 
/opt/rails-review/rails-8.1.4.1/actioncable/lib/action_cable/connection/subscriptions.rb:44:in `add'
registered identifiers after subscribe attempt: ["{\"channel\":\"GuardedChannel\"}"]
messages transmitted to the client so far: []

== step 2: attacker sends a "message" command invoking the privileged #leak action ==

privileged action executed despite #subscribed raising: true
messages transmitted to the client in total: [{:identifier=>"{\"channel\":\"GuardedChannel\"}", 
:message=>{:secret=>"classified room contents"}}]

ZOMBIE SUBSCRIPTION CONFIRMED: the channel stayed registered and dispatchable
after its #subscribed callback raised, with no confirmation or rejection ever sent.
```
Output from a test run of the script, showing the `AuthFailure` raised inside `#subscribed` being logged and swallowed, 
the channel remaining in `subscriptions.identifiers` afterwards, zero messages transmitted to the client at that point, 
and the second "message" command then dispatching `#leak` without an error -- `privileged action executed despite 
#subscribed raising: true`, with the leaked payload itself present in the transmitted-messages list -- proving the 
registered-but-never-confirmed-or-rejected channel was fully dispatchable

Recommendation
A subscription must not become dispatchable, and must not retain a slot in the connection's dispatch table, until the 
channel's `#subscribed` callback -- including whatever authorisation check it performs -- has completed without 
raising, or has explicitly called `#reject`.  Fail closed: any interruption partway through subscribing must leave the 
channel in the same state an explicit rejection already leaves it in, not in whatever partially constructed state 
happened to exist when the exception was raised.

More specifically, in `actioncable/lib/action_cable/connection/subscriptions.rb`'s `Subscriptions#add`, wrap the call 
to `subscription.subscribe_to_channel` in a `begin`/`rescue Exception`/`raise` block that calls 
`remove_subscription(subscription)` before re-raising.  Any exception from `#subscribed` or from a `before_subscribe` 
callback will then tear the registration back down in the same way an explicit `#reject` already does via 
`reject_subscription` -- deleting the entry from `@subscriptions` and running the channel's `#unsubscribe` callbacks 
such that any streams already opened with `stream_from` or `stream_for` before the exception are cleanly torn down via 
the existing `on_unsubscribe :stop_all_streams` hook.  The original exception continues to propagate unchanged to 
`execute_command`'s existing `rescue Exception => e`, so that current logging and any application-level `rescue_from` 
handling are unaffected.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/
````
