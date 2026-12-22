---
title: OWASP CSRFGuard <=4.5.0 Master Cross-Site Request Forgery (CSRF) Token Disclosure via Fail-Open Referer Validation and Spoofable Client-Side Domain Checks
source: https://seclists.org/fulldisclosure/2026/Dec/53
source_host: seclists.org
clip_date: 2026-12-22T15:31:22+08:00
trace_id: 2a31fb34-b8ff-4daa-b8e1-28c0e4e8d205
content_hash: 49fe7c64569f4bf3141bed5fa7f5ad9997282ada5a3b674ec241dc98e808f2de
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
notion_page_id: 43e75244-d011-819c-9d2b-fb09a9070308
ioc:
  cves: []
  cwes: []
  hashes:
    - 5417df4c89d93735b47a368db1e493d5
  domains: []
  tools: []
  techniques: []
---

## Full Disclosure mailing list archives

## OWASP CSRFGuard <=4.5.0 Master Cross-Site Request Forgery (CSRF) Token Disclosure via Fail-Open Referer Validation and Spoofable Client-Side Domain Checks

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Thu, 17 Dec 2026 22:33:18 +0000  

* * *

````swift
CSRFGuard versions 4.5.0 and below (as well as the current snapshot) include a client-side anti-forgery script delivery 
action that discloses the current cross-site request forgery (CSRF) master token to any requester that omits the 
`Referer` request header, since the sole access control gating that disclosure is enclosed in an `if (refererHeader != 
null)` block and is skipped entirely when the header is absent rather than treated as a validation failure.  The 
companion client-side origin guard enshrined inside the delivered script compares the including page's Document Object 
Model (DOM) `document.domain` accessor against the server-rendered origin, yet `document.domain` is an ordinary 
configurable accessor on `Document.prototype` -- unlike the `[LegacyUnforgeable]` `window.location` -- so an including 
page may shadow the property with `Object.defineProperty` before the inclusion takes effect.  Validation of the 
anti-forgery token on the protected, state-changing endpoints treats possession of the correct token value as both 
necessary and sufficient and performs no independent server-side check of the request's actual origin.  A 
closely-related defect occupies the same Referer-checking block: when the pattern check fails and the subsequent 
domain-match check also fails, `writeJavaScript` invokes `response.sendError(403)` a second time on the 
already-committed response, raising an uncaught `IllegalStateException` that escapes thereafter as a HyperText Transfer 
Protocol (HTTP) 500 response rather than a clean 403.

Impact
An attacker who lures a victim to an attacker-controlled page or who controls a same-site context the victim's browser 
will attach cookies to (e.g., via the XSS vulnerability that we published today), may leverage this defect to load the 
vulnerable token-delivery script cross-origin, defeat the client-side origin guard by pre-shadowing `document.domain`, 
and read the victim's live cross-site request forgery (CSRF) master token directly out of the plain-text response body. 
 With the nonce in the attacker's possession, the attacker may forge arbitrary state-changing requests against every 
operation the victim's session is authorised to access, completely bypassing the purported CSRF protections of this 
library, since the server-side validation path checks only for a matching token value and does not perform independent 
binding to the request's actual origin.

Alongside the primary bypass, a companion request carrying a `Referer` that failed the tightened 
`http://localhost:80.*` overlay pattern produced an HTTP 500 response -- an uncontrolled error page whose body carried 
the uncaught `IllegalStateException` -- in place of the intended 403, degrading diagnostic signal and offering latent 
reconnaissance value to an attacker probing deployment configuration.  That a double `response.sendError(403)` 
invocation persists in a supposedly mature security library underscores how basic unit-test coverage and code-review 
discipline around error paths have been neglected, leaving both the fail-open bypass and an uncaught exception in 
shipped code.

Examples
The Code
The only access control on `JavaScriptServlet.doGet` is the Referer check enshrined inside the private 
`writeJavaScript(CsrfGuard, HttpServletRequest, HttpServletResponse)` overload.  The check is structured as an `if 
(refererHeader != null)` block: when the header is present and fails either the pattern or domain comparison, 
`hasError` is set and an HTTP 403 response is returned, yet when the header is simply absent the entire block -- 
pattern check and domain check alike -- is skipped and `hasError` remains `false`.  Suppressing the `Referer` header on 
an outgoing cross-origin request is a standard, fully attacker-controlled technique (`referrerpolicy="no-referrer"` on 
the triggering `<script>` tag, or an equivalent page-level `<meta>` policy), so this fail-open branch is trivially and 
reliably reachable.

Even when a `Referer` header is present, the pattern half of the check is a no-op by default: `REFERER_PATTERN` 
defaults to `.*`, which matches every possible value, including an attacker's own origin.  The shipped 
`csrfguard.properties` repeats the default explicitly and, in its own inline comment, describes the client-side 
JavaScript as the "primary" defence against JavaScript hijacking and the Referer header check as merely "defense in 
depth" -- a claim that is demonstrably false given that the client-side guard provides no real security boundary.

Once the fail-open branch is taken, `writeJavaScript(HttpServletRequest, HttpServletResponse)` embeds the live master 
token directly into the generated JavaScript source as a plain string substitution, and `getMasterToken` resolves or 
creates a logical session for whichever caller is asking, with no requirement that the caller has previously interacted 
with the application through the protected filter chain.  `CsrfGuardFilter.handleSession` furthermore invokes 
`TokenService.generateTokensIfAbsent` unconditionally on every request bearing an existing logical session, so an 
authenticated victim is guaranteed to have a master token resident long before any attacker-induced fetch takes place.

The generated `csrfguard.js` gates all of its token-handling logic behind `isValidDomain(document.domain, 
'%DOMAIN_ORIGIN%')`, with an inline comment claiming the gate stops the script from being hijacked by "malicious HTML". 
 `document.domain`, however, is an ordinary configurable accessor on `Document.prototype` -- unlike the 
`[LegacyUnforgeable]` `window.location` -- so a page that includes this script cross-origin may shadow the property 
with `Object.defineProperty` before the `<script>` tag is attached.  A classic cross-origin `<script>` executes in the 
realm of the including page, so this masquerade allows the Document Object Model (DOM) comparison to pass under the 
attacker's control.  The victim host needed for the spoof is predictable: `%DOMAIN_ORIGIN%` falls back to the request's 
own host when `org.owasp.csrfguard.domainOrigin` is unset (its default), which is simply the hostname the attacker is 
already targeting.  Once the check passes, the master token is exposed therewithin through `console.debug` on the very 
next line.

On the validation side, `CsrfValidator.isTokenValidInRequest` and the `TokenService` method it invokes treat possession 
of the correct token value as both necessary and sufficient: the comparison is a plain `String.equals` against the 
stored master token, with a check of neither the request's `Origin` nor `Referer`.  Simple `GET`/`POST` requests never 
trigger a Cross-Origin Resource Sharing (CORS) preflight in the first place, so there is no browser-enforced permission 
gate on sending these requests cross-origin -- the only gate this library constructs is the fail-open Referer guard.

```java
private void writeJavaScript(final CsrfGuard csrfGuard, final HttpServletRequest request, final HttpServletResponse 
response) throws IOException {
    final String refererHeader = request.getHeader("referer");

    boolean hasError = false;
    final Pattern javascriptRefererPattern = csrfGuard.getJavascriptRefererPattern();
    if (refererHeader != null) {
        if (!javascriptRefererPattern.matcher(refererHeader).matches()) {
            csrfGuard.getLogger().log(LogLevel.Error, String.format("Referer domain %s does not match regex: %s", 
refererHeader, javascriptRefererPattern.pattern()));
            response.sendError(403);
            hasError = true;
        }

        if (csrfGuard.isJavascriptRefererMatchDomain()) {
            final boolean isJavascriptRefererMatchProtocol = csrfGuard.isJavascriptRefererMatchProtocol();
            final String url = request.getRequestURL().toString();
            final String requestProtocolAndDomain = CsrfGuardUtils.httpProtocolAndDomain(url, 
isJavascriptRefererMatchProtocol);
            final String refererProtocolAndDomain = CsrfGuardUtils.httpProtocolAndDomain(refererHeader, 
isJavascriptRefererMatchProtocol);
            if (!refererProtocolAndDomain.equals(requestProtocolAndDomain)) {
                csrfGuard.getLogger().log(LogLevel.Error, String.format("Referer domain %s does not match request 
domain: %s", refererHeader, url));
                hasError = true;
                response.sendError(403);
            }
        }
    }

    if (!hasError) {
        final String javascriptPath = request.getContextPath() + request.getServletPath();
        if (javascriptUris.size() < 100) {
            javascriptUris.add(javascriptPath);
        }
        writeJavaScript(request, response);
    }
}
```
Code snippet from `org.owasp.csrfguard.servlet.JavaScriptServlet`, 
`csrfguard/src/main/java/org/owasp/csrfguard/servlet/JavaScriptServlet.java`, lines 227-264, showing the `if 
(refererHeader != null)` block that skips both the pattern and domain checks on an absent header

```java
public static final StringJsConfigParameter REFERER_PATTERN  = new StringJsConfigParameter("referer-pattern", 
"org.owasp.csrfguard.JavascriptServlet.refererPattern", ".*");
```
Code snippet from `org.owasp.csrfguard.config.properties.javascript.JavaScriptConfigParameters`, 
`csrfguard/src/main/java/org/owasp/csrfguard/config/properties/javascript/JavaScriptConfigParameters.java`, line 41, 
showing the `.*` default that matches any value

```properties
# Allows the developer to specify a regular expression describing the required value of the
# Referer header. Any attempts to access the servlet with a Referer header that does not
# match the captured expression is discarded. Inclusion of referer header checking is to
# help minimize the risk of JavaScript Hijacking attacks that attempt to steal tokens from
# the dynamically generated JavaScript. While the primary defenses against JavaScript
# Hijacking attacks are implemented within the dynamic JavaScript itself, referer header
# checking is implemented to achieve defense in depth.
org.owasp.csrfguard.JavascriptServlet.refererPattern = .*
```
Code snippet from `csrfguard/src/main/resources/csrfguard.properties`, lines 369-376, showing the project's own 
(inaccurate) framing of which control is primary and the permissive shipped pattern

```java
code = code.replace(TOKEN_NAME_IDENTIFIER, StringUtils.defaultString(csrfGuard.getTokenName()))
           .replace(TOKEN_VALUE_IDENTIFIER, StringUtils.defaultString(getMasterToken(request, csrfGuard)))
           /* ...further placeholder substitutions omitted... */ ;

response.getWriter().write(code);
```
Code snippet from `org.owasp.csrfguard.servlet.JavaScriptServlet`, 
`csrfguard/src/main/java/org/owasp/csrfguard/servlet/JavaScriptServlet.java`, lines 191-208, showing the master token 
being templated directly into the response body

```java
private static String getMasterToken(final HttpServletRequest request, final CsrfGuard csrfGuard) {
    final LogicalSessionExtractor sessionKeyExtractor = csrfGuard.getLogicalSessionExtractor();
    final LogicalSession logicalSession = sessionKeyExtractor.extractOrCreate(request);

    return csrfGuard.getTokenService().getMasterToken(logicalSession.getKey());
}
```
Code snippet from `org.owasp.csrfguard.servlet.JavaScriptServlet`, 
`csrfguard/src/main/java/org/owasp/csrfguard/servlet/JavaScriptServlet.java`, lines 211-216, showing `extractOrCreate` 
serving any first-contact caller

```java
// TODO this is not needed in case of un-protected pages
final String requestURI = httpServletRequest.getRequestURI();
final String generatedToken = csrfGuard.getTokenService().generateTokensIfAbsent(logicalSessionKey, 
httpServletRequest.getMethod(), requestURI);

CsrfGuardUtils.addResponseTokenHeader(csrfGuard, httpServletRequest, interceptRedirectResponse, new 
TokenTO(Collections.singletonMap(requestURI, generatedToken)));
```
Code snippet from `org.owasp.csrfguard.CsrfGuardFilter`, 
`csrfguard/src/main/java/org/owasp/csrfguard/CsrfGuardFilter.java`, lines 101-105, showing the master token being 
generated unconditionally for every request with an existing session (the project's own `TODO` on line 101 acknowledges 
this fires regardless of protection status)

```javascript
/**
*  check if valid domain based on domainStrict
*/
function isValidDomain(current, target) {
    var result = false;

    /* check exact or subdomain match */
    if (current === target) {
        result = true;
    } else if ('%DOMAIN_STRICT%' === false) {
        if (target.charAt(0) === '.') {
            result = endsWith(current, target);
        } else {
            result = endsWith(current, '.' + target);
        }
    }

    return result;
}
```
Code snippet from `csrfguard/src/main/resources/csrfguard.js`, lines 220-235, showing `isValidDomain` comparing the 
attacker-overridable `document.domain` against the target origin (note also that JavaScriptServlet substitutes 
'%DOMAIN_STRICT%' with the string 'true' or 'false', making `'%DOMAIN_STRICT%' === false` permanently evaluate to 
`false` and rendering subdomain matching dead code)

```javascript
/*
* Only inject the tokens if the JavaScript was referenced from HTML that
* was served by us. Otherwise, the code was referenced from malicious HTML
* which may be trying to steal tokens using JavaScript hijacking techniques.
* The token is now removed and fetched using another POST request to solve,
* the token hijacking problem.
*/
if (isValidDomain(document.domain, '%DOMAIN_ORIGIN%')) {
    var tokenName = '%TOKEN_NAME%';
    var masterTokenValue = '%TOKEN_VALUE%';
    console.debug('Master token [' + tokenName + ']: ', masterTokenValue);
```
Code snippet from `csrfguard/src/main/resources/csrfguard.js`, lines 585-595, showing the Document Object Model (DOM) 
gate guarding the master token's exposure through `console.debug`, contradicting the comment's claim (lines 589-590) 
that the token has been "removed" from this code path

```java
private boolean isTokenValidInRequest(final HttpServletRequest request, final HttpServletResponse response, final 
String resourceIdentifier) {
    boolean isValid = false;

    final CsrfGuard csrfGuard = CsrfGuard.getInstance();
    final LogicalSession logicalSession = csrfGuard.getLogicalSessionExtractor().extract(request);

    if (Objects.nonNull(logicalSession)) {
        final TokenService tokenService = getTokenService();
        final String logicalSessionKey = logicalSession.getKey();
        final String masterToken = tokenService.getMasterToken(logicalSessionKey);

        if (Objects.nonNull(masterToken)) {
            try {
                final TokenBO tokenBO = tokenService.verifyToken(request, resourceIdentifier, logicalSessionKey, 
masterToken);
                /* ...rotation/response-header emission omitted... */
                isValid = true;
            } catch (final CsrfGuardException e) {
                callActionsOnError(request, response, e);
            }
        }
    }

    return isValid;
}
```
Code snippet from `org.owasp.csrfguard.CsrfValidator`, 
`csrfguard/src/main/java/org/owasp/csrfguard/CsrfValidator.java`, lines 195-227, showing validation driven entirely by 
token possession

```java
private TokenBO verifyMasterToken(final String storedToken, final String tokenFromRequest) throws CsrfGuardException {
    if (storedToken.equals(tokenFromRequest)) {
        return new TokenBO().setUsedMasterToken(tokenFromRequest);
    } else {
        throw new CsrfGuardException(MessageConstants.MISMATCH_MASTER_TOKEN_MSG);
    }
}
```
Code snippet from `org.owasp.csrfguard.token.service.TokenService`, 
`csrfguard/src/main/java/org/owasp/csrfguard/token/service/TokenService.java`, lines 290-296, showing the single 
string-equality comparison that is the entirety of server-side validation

Dynamic Exploitation
The following request-response pair demonstrates the issue.  In a browser-based attack, this is readily triggered by 
loading the script cross-origin with `Referer` suppression -- via `<meta name="referrer" content="no-referrer">` or 
`<script src="https://vuln.service/JavaScriptServlet"; referrerpolicy="no-referrer"></script>` -- after shadowing 
`document.domain` with `Object.defineProperty` so `isValidDomain` evaluates to `true`.  Since cross-origin `<script>` 
inclusions are exempt from Cross-Origin Resource Sharing (CORS) read restrictions and execute directly within the 
attacker's realm, the attacker can capture the master token immediately (for instance, by hooking `console.debug`, 
`XMLHttpRequest.prototype.setRequestHeader`, or `HTMLFormElement.prototype.submit`) and proceed to issue forged, 
state-changing requests on the victim's behalf.

```http
GET /JavaScriptServlet HTTP/1.1
Host: localhost:8080
User-Agent: curl/8.21.0
Accept: */*
```
A bare first-contact HTTP request with neither a `Referer` header nor a session cookie

```http
HTTP/1.1 200
Cache-Control: no-cache, no-store
Pragma: no-cache
Expires: 0
Set-Cookie: JSESSIONID=5417DF4C89D93735B47A368DB1E493D5; Path=/; HttpOnly
Content-Type: text/javascript;charset=ISO-8859-1
Transfer-Encoding: chunked
```
The server took the fail-open branch, allocated a fresh logical session, and returned the generated bootstrap script

```javascript
var masterTokenValue = 'R62Y-TKXE-Q2GC-I99B-LEMO-7W9B-ZIWA-GPPK';
```
Verbatim line from the response body (line 594 of the generated script), disclosing a live, currently-valid cross-site 
request forgery master token to the anonymous caller
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````
