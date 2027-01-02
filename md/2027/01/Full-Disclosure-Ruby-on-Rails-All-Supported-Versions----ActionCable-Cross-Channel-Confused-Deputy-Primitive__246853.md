---
title: "Full Disclosure: Ruby on Rails All Supported Versions -- ActionCable Cross-Channel Confused Deputy Primitive"
source: https://seclists.org/fulldisclosure/2027/Jan/6
source_host: seclists.org
clip_date: 2027-01-03T00:13:33+08:00
trace_id: 7975bcec-0d79-487f-bf8c-124aa39c1044
content_hash: 4546191e89929e2c7d459e1a47b5495876c5c66839abee26971e4d15bca4cf24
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
notion_page_id: 44975244-d011-8183-9772-e3f63147c385
ioc: null
---

## Full Disclosure mailing list archives

## Ruby on Rails All Supported Versions -- ActionCable Cross-Channel Confused Deputy Primitive

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Wed, 30 Dec 2026 20:46:56 +0000  

* * *

````swift
Ruby on Rails' Action Cable -- versions <=8.1.4.1, <=8.0.5, <=7.2.4 -- builds the broadcasting identifier a channel 
hands to its publish/subscribe (pub/sub) layer by joining the channel's namespace-derived name and one or more 
arbitrary `broadcastable` values with an unescaped `:` delimiter, so a `broadcastable` value that itself contains a 
literal `:` can make the resulting identifier indistinguishable from the identifier an entirely different channel 
derives for a different set of `broadcastable`s.

Impact
Any channel whose own code passes a raw, caller-influenced string into `stream_for` -- a pattern explicitly supported 
by Rails' own documentation examples (such as `CommentsChannel.broadcasting_for("all")`), rather than passing an Active 
Record model or other object that responds to `to_gid_param` -- lets a connected WebSocket client choose the literal 
text of part of its own broadcasting identifier.  Importantly, `stream_from` is a distinct, unrelated idiom that takes 
its broadcasting argument directly as the entire pub/sub channel name, without a `channel_name` prefix and without a 
call to `broadcasting_for`/`serialize_broadcasting`, so it never reaches the join this finding concerns and does not 
carry equivalent uniqueness guarantees to defeat.  `ActionCable::Connection::Subscriptions#add` JSON-decodes the 
client-supplied identifier string without any validation and passes the resulting hash straight into 
`Channel::Base#initialize`'s `@params`, which is exactly where such channels typically source the `broadcastable` value 
-- the documented idiom is `post = Post.find(params[:id]); stream_for post` and real applications commonly use a 
plainer variant such as `stream_for params[:room]`.  `Object#to_param` is a bare alias for `to_s` without escaping, so 
a value containing a literal `:` is joined into the final identifier exactly as supplied.  A suitably chosen value, as 
a result, makes the identifier for one `(channel, broadcastable)` pair collide with the identifier that Rails 
independently derives for a different `(channel, broadcastable)` pair -- a namespaced channel `Chat::RoomChannel` whose 
`channel_name` collapses to `chat:room` streaming on resource `42` produces the identifier `chat:room:42`, which is 
identical to the identifier that an unrelated, non-namespaced `ChatChannel` produces when it streams on the 
attacker-chosen string `"room:42"`.  This behaviour is identical across all three affected branch lines and has been 
present since Action Cable's inception.

As such, given that Action Cable's pub/sub layer (`ActionCable.server.broadcast`/`pubsub.subscribe`) treats the 
identifier string as the sole addressing key, two channels whose identifiers collide this way receive each other's 
traffic: a client subscribed through the lower-value channel with an attacker-chosen `broadcastable` is transmitted 
every message the application broadcasts to the colliding identifier on the other channel, while a `broadcast_to` call 
made against one channel believing its identifier space is private is also delivered to any subscriber of the other.  
This directly defeats the guarantee `Broadcasting#broadcasting_for`'s own documentation makes -- `"Returns a unique 
broadcasting identifier for this model in this channel"` -- and, wherever the colliding channels enforce different 
authorisation in their own subscribed callbacks, which is a common pattern once an application has more than a handful 
of channels, turns that broken promise into a cross-channel information-disclosure or message-injection primitive 
without requiring any additional defect in the application.

Examples
Sample Code
The following demonstrates the issue via code from 8.1.4.1; the same structures exist within the other two codebases 
unless specifically stated otherwise, with exact line numbers on the older branches omitted for brevity.

`ActionCable::Channel::Naming#channel_name` collapses the `::` module-namespace separator in a channel's own class name 
into a single `:`, which is the documented, intended behaviour for a namespaced channel's own prefix.  
`ActionCable::Channel::Broadcasting#broadcasting_for` then joins that prefix and the caller's `broadcastable`s with the 
identical `:` character through `serialize_broadcasting`, whose two leaf branches -- `to_gid_param` for 
GlobalID-capable objects and `to_param` for everything else -- return their completely unescaped value, so the two uses 
of `:` -- the trusted namespace separator and an untrusted data value -- are indistinguishable once joined.

The `broadcastable` value a channel passes to `stream_for` is frequently derived from `params`, but `params` on a 
channel is filled entirely from client-supplied data without any framework-level validation of its shape or contents.

```ruby
class Object
  # Alias of <tt>to_s</tt>.
  def to_param
    to_s
  end
end
```
Code snippet from `activesupport/lib/active_support/core_ext/object/to_param.rb`, lines 6-10, showing that the branch 
of `serialize_broadcasting` that handles any plain `String` or `Integer` `broadcastable` does not perform any escaping

```ruby
def initialize(connection, identifier, params = {})
  @connection = connection
  @identifier = identifier
  @params     = params
```
Code snippet from `actioncable/lib/action_cable/channel/base.rb`'s `Base#initialize`, lines 164-167, showing 
`id_options` received unmodified as `@params`, from which a channel's own subscribed callback typically reads the value 
it passes to `stream_for`

```ruby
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
Code snippet from `actioncable/lib/action_cable/connection/subscriptions.rb`'s `Subscriptions#add`, lines 33-48, 
showing the client's raw identifier string JSON-decoded with no validation and passed as `id_options` straight into 
`subscription_klass.new`

```ruby
module ClassMethods
  # Returns the name of the channel, underscored, without the `Channel` ending. If
  # the channel is in a namespace, then the namespaces are represented by single
  # colon separators in the channel name.
  #
  #     ChatChannel.channel_name # => 'chat'
  #     Chats::AppearancesChannel.channel_name # => 'chats:appearances'
  #     FooChats::BarAppearancesChannel.channel_name # => 'foo_chats:bar_appearances'
  def channel_name
    @channel_name ||= name.delete_suffix("Channel").gsub("::", ":").underscore
  end
end
```
Code snippet from `actioncable/lib/action_cable/channel/naming.rb`, lines 11-20, showing that Rails converts the 
module-namespace separator into `:`

```ruby
# Returns a unique broadcasting identifier for this `model` in this channel:
#
#     CommentsChannel.broadcasting_for("all") # => "comments:all"
#
# You can pass an array of objects as a target (e.g. Active Record model), and it would
# be serialized into a string under the hood.
def broadcasting_for(broadcastables)
  serialize_broadcasting([ channel_name ] + Array(broadcastables))
end

private
  def serialize_broadcasting(object) # :nodoc:
    case
    when object.is_a?(Array)
      object.map { |m| serialize_broadcasting(m) }.join(":")
    when object.respond_to?(:to_gid_param)
      object.to_gid_param
    else
      object.to_param
    end
  end
```
Code snippet from `actioncable/lib/action_cable/channel/broadcasting.rb`, lines 18-38, showing the broken promise and 
the unescaped join that directly violates said promise; for completeness, it should be noted that there are minor 
method signature differences on `broadcasting_for` between versions, though they have zero practical impact

Dynamic Testing
Testing leveraged a simple script that utilises Action Cable's own, unmodified `ActionCable::Channel::Naming` and 
`ActionCable::Channel::Broadcasting` modules, calling `broadcasting_for` the same way that `stream_for` does internally.

```ruby
#!/usr/bin/env ruby
# frozen_string_literal: true
#
# Reproduces the ActionCable::Channel::Broadcasting identifier collision using the
# project's own, unmodified Naming and Broadcasting modules -- no Rails application,
# connection, or WebSocket client is needed, because the defect is entirely inside
# broadcasting_for's string construction.
#
# Run from inside a checkout of the affected actioncable gem, with the matching
# activesupport gem's lib/ directory on the load path, e.g.:
#   ruby -I<<REPLACE ME -- path to activesupport/lib>> reproduce_collision.rb

require "active_support/concern"
require "active_support/core_ext/object/to_param"
require "active_support/core_ext/string/inflections"
require "action_cable/channel/naming"
require "action_cable/channel/broadcasting"

# A namespaced channel: Naming#channel_name collapses "::" to ":", so
# Chat::RoomChannel's channel_name is "chat:room".
module Chat
  class RoomChannel
    include ActionCable::Channel::Naming
    include ActionCable::Channel::Broadcasting
  end
end

# An unrelated, non-namespaced channel that streams on a raw, caller-supplied string --
# the same shape as the `stream_for params[:room]` idiom seen in real applications.
class ChatChannel
  include ActionCable::Channel::Naming
  include ActionCable::Channel::Broadcasting
end

privileged_identifier = Chat::RoomChannel.broadcasting_for(42)
attacker_identifier   = ChatChannel.broadcasting_for("room:42")

puts "Chat::RoomChannel.broadcasting_for(42)       => #{privileged_identifier.inspect}"
puts "ChatChannel.broadcasting_for(\"room:42\")      => #{attacker_identifier.inspect}"
puts "Identifiers collide: #{privileged_identifier == attacker_identifier}"
```
A sample script that demonstrates the issue, written for 8.1.4.1 (minor adjustments are necessary from the 8.0.y and 
7.2.y branches)

```text
Chat::RoomChannel.broadcasting_for(42)       => "chat:room:42"
ChatChannel.broadcasting_for("room:42")      => "chat:room:42"
Identifiers collide: true
```
Output from the above, run against the real, unmodified 
`actioncable/lib/action_cable/channel/{naming,broadcasting}.rb`, showing the collision

Recommendation
The delimiter used to join the components of a composite identifier must never also be able to appear, unescaped, 
inside one of those components; wherever a composite identifier is built by concatenating untrusted values with a fixed 
separator character, every individual component needs that separator -- and the escape character used to protect it -- 
neutralised before the join runs, not merely validated afterwards once the identifier is already ambiguous.

More specifically, in `actioncable/lib/action_cable/channel/broadcasting.rb`'s `serialize_broadcasting()`, each of the 
two leaf branches (`object.to_gid_param` and `object.to_param`) should pass its result through an escaping step that 
doubles any literal backslash (`\`) and prefixes any literal `:` with a backslash, before that value is joined with 
other components using the same `:` separator; `broadcasting_for()` should keep prepending the trusted, 
framework-derived `channel_name` unescaped so the documented, non-colliding outputs for every `broadcastable` that does 
not, itself, contain a `:` or `\` are unaffected, joining it to the now-escaped serialisation of the `broadcastable` 
components with a single explicit `:`.  Also, because 8.0.5 and 7.2.4 expose `broadcasting_for(model)` with a 
single-argument signature (`serialize_broadcasting([ channel_name, model ])`) rather than 8.1.4.1's 
`broadcasting_for(broadcastables)`, the equivalent restructuring on those two tags prepends `channel_name` to 
`serialize_broadcasting(model)` directly, without the `Array(broadcastables)` wrapping that 8.1.4.1 uses.

Suggested 8.1.4.1 patch-diff:
```diff
diff --git a/actioncable/lib/action_cable/channel/broadcasting.rb b/actioncable/lib/action_cable/channel/broadcasting.rb
--- a/actioncable/lib/action_cable/channel/broadcasting.rb
+++ b/actioncable/lib/action_cable/channel/broadcasting.rb
@@ -22,7 +22,9 @@
         # You can pass an array of objects as a target (e.g. Active Record model), and it would
         # be serialized into a string under the hood.
         def broadcasting_for(broadcastables)
-          serialize_broadcasting([ channel_name ] + Array(broadcastables))
+          components = Array(broadcastables)
+          return channel_name if components.empty?
+          "#{channel_name}:#{serialize_broadcasting(components)}"
         end
 
         private
@@ -31,8 +33,21 @@
             when object.is_a?(Array)
               object.map { |m| serialize_broadcasting(m) }.join(":")
             when object.respond_to?(:to_gid_param)
-              object.to_gid_param
+              escape_broadcasting_component(object.to_gid_param)
             else
-              object.to_param
+              escape_broadcasting_component(object.to_param)
             end
+          end
+
+          # Escapes any literal backslash or `:` in a single serialized
+          # broadcasting component so it can never be mistaken for the `:`
+          # delimiter that joins components together. Without this, the
+          # `channel_name` prefix (determined solely by the channel's own
+          # class hierarchy) and an arbitrary broadcastable value (which may
+          # be attacker-controlled, e.g. a raw string passed to `stream_for`)
+          # are joined with that same unescaped delimiter, so a broadcastable
+          # value that itself contains a `:` can make two unrelated channels
+          # produce the identical "unique" broadcasting identifier.
+          def escape_broadcasting_component(string) # :nodoc:
+            string.to_s.gsub(/[\\:]/) { |m| "\\#{m}" }
           end
       end

```

```text
channel_name = "action_cable:channel:broadcasting_test:chat"
broadcasting_for(Room.new(1))                    = "action_cable:channel:broadcasting_test:chat:Room#1-Campfire"
broadcasting_for([Room.new(1), Room.new(2)])      = 
"action_cable:channel:broadcasting_test:chat:Room#1-Campfire:Room#2-Campfire"
broadcasting_for("hello")                         = "action_cable:channel:broadcasting_test:chat:hello"
```
Output from the Rails unit test before and after patching shows identical "working" behaviour (that it fixes the issue 
is not covered in the existing unit test)
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/
````
