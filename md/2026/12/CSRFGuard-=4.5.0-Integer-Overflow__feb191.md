---
title: CSRFGuard <=4.5.0 Integer Overflow
source: https://seclists.org/fulldisclosure/2026/Dec/55
source_host: seclists.org
clip_date: 2026-12-22T15:32:14+08:00
trace_id: 70872308-d7d5-4c27-8d2a-9d62533250ba
content_hash: deb1b66b2dd78ab32aa2559fd184bbc1aa5740c3278779878cd6d647dd4dd4f3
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
notion_page_id: 43e75244-d011-8185-bd98-c696c7909710
ioc: null
---

## Full Disclosure mailing list archives

## CSRFGuard <=4.5.0 Integer Overflow

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Fri, 18 Dec 2026 12:28:46 +0000  

* * *

````swift
CSRFGuard versions 4.5.0 and below (as well as the current snapshot) contain a variety of integer overflows.  
Importantly, while these, if actualised, would cause things like empty tokens, this write-up recognises the issue as 
yet another example of poor coding standards, weak unit testing, and poor code review -- this advisory should be taken 
as another signal of the library's rather questionable quality, not as a "serious" vulnerability in its own right (for 
that, look at the cross-site scripting, cross-site request forgery protections bypass, and weaponised open redirects 
that we published against this library).

Impact
The impact varies, but in the example that we present below, if `org.owasp.csrfguard.TokenLength` is set to 
`Integer.MAX_VALUE` (`2147483647` in the current Java standards), every master token and every per-page token that the 
library creates is the empty string, `""`.  Any cross-site request carrying the configured token parameter (or, for 
asynchronous JavaScript and extensible markup language (AJAX) requests, the configured token header) with an empty 
value therewithin passes validation, since `verifyMasterToken("", "")` and `pageToken.equals("")` both return `true`.  
In such configurations -- as absurd as they would be (maybe you just really love large nonces?) -- attackers need not 
guess or steal the token, beyond, of course, trying an empty value.  Importantly, no exception is raised, no warning is 
logged at start-up or at token-generation time, and the shipped JavaScript injects the empty value into forms, so 
legitimate users continue to transact normally.  Nothing would prompt the operator to notice that cross-site request 
forgery (CSRF) protection has been lost and, for all intents and purposes, gelded, so the deployment would remain 
exposed until the configuration value was changed.

Of course, it should also be recognised that not having an upper bound on `org.owasp.csrfguard.TokenLength` means that 
higher values leave the system open to trivial denial-of-service attacks, out-of-memory errors, and other issues -- 
again this advisory is to make a point, not a discussion on the "realistic" nature of the thing.

Examples
For the sake of brevity, given the number of other advisories (and much higher severity) that we have issued today 
against this system, we will provide a single example for this vulnerability -- an overflow caused by 
`org.owasp.csrfguard.TokenLength` being set to `Integer.MAX_VALUE`'s value (`2147483647`).  Please note that there are 
many, many other vulnerabilities within CSRFGuard, as well as other issues (e.g., various other CSRF bypasses, token 
fixation, writing sensitive data -- the nonce -- to URLs, and improper exception handling coupled with various edge 
cases), but this will be our last, for now, tied to CSRFGuard -- the rest are left as exercises for the reader.

The Code
The token generator builds its output one character at a time, looping whilst `i < len + 1` is `true`.  The expression 
`len + 1` is evaluated in signed thirty-two-bit `int` arithmetic without an overflow guard -- at `len = 
Integer.MAX_VALUE` the addition wraps to `Integer.MIN_VALUE`, which, in turn, causes the condition `1 < -2147483648` -- 
an obviously false condition -- such that the loop body never runs and the method returns `sb.toString()` against an 
empty `StringBuilder`.  The method does not assert that its output is non-empty or has the requested length before 
returning (of course, if either assertion were in place without properly guarding in the first place, we would have 
another set of issues and vulnerabilities).

The configured token length is read from `org.owasp.csrfguard.TokenLength` and checked solely against a lower bound of 
four characters.  No upper bound is enforced, so `2147483647` passes validation and is stored as the token length used 
for the whole application lifetime.  The call site `TokenUtils.generateRandomToken` forwards the value verbatim to 
`RandomGenerator.generateRandomId` and catches only thrown exceptions -- an empty return value raises none, so the 
zero-length token reaches the in-memory holder unchanged.

`TokenService.verifyToken` rejects a submitted token solely when `Objects.isNull(tokenFromRequest)` returns `true`.  An 
empty-string submitted value falls through to the `else` branch and is handed to `verifyMasterToken` or 
`verifyPageToken` as if it were a genuine candidate.  Thereafter, `verifyMasterToken` performs a plain `String.equals` 
between the stored token and the submitted one; when both are `""`, the comparison succeeds and the request is 
admitted.  The same holds in token-per-page mode, where `pageToken.equals(tokenFromRequest)` compares an empty stored 
page token with an empty submitted token.

```java
public static String generateRandomId(final SecureRandom secureRandom, final int len) {
    final StringBuilder sb = new StringBuilder();

    for (int i = 1; i < len + 1; i++) {
        final int index = secureRandom.nextInt(CHARSET.length);
        final char c = CHARSET[index];
        sb.append(c);

        if ((i % 4) == 0 && i < len) {
            sb.append('-');
        }
    }

    return sb.toString();
}
```
Code snippet from `org.owasp.csrfguard.util.RandomGenerator`, 
`csrfguard/src/main/java/org/owasp/csrfguard/util/RandomGenerator.java`, lines 56 through 70, showing the unchecked 
`len + 1` loop bound that wraps around at `Integer.MAX_VALUE`

```java
private int getTokenLength(final Properties properties) {
    final int tokenLength = PropertyUtils.getProperty(properties, ConfigParameters.TOKEN_LENGTH);

    if (tokenLength < 4) {
        throw new IllegalArgumentException("The token length cannot be less than 4 characters. The recommended default 
value is: " + ConfigParameters.TOKEN_LENGTH.getDefaultValue());
    }

    return tokenLength;
}
```
Code snippet from `org.owasp.csrfguard.config.PropertiesConfigurationProvider`, 
`csrfguard/src/main/java/org/owasp/csrfguard/config/PropertiesConfigurationProvider.java`, lines 599 through 607, 
showing that only a lower bound is enforced on the token length

```java
public static String generateRandomToken() {
    try {
        final CsrfGuard csrfGuard = CsrfGuard.getInstance();
        return RandomGenerator.generateRandomId(csrfGuard.getPrng(), csrfGuard.getTokenLength());
    } catch (final Exception e) {
        final String errorLiteral = MessageConstants.RANDOM_TOKEN_FAILURE_MSG + " - " + "%s";
        throw new CSRFGuardTokenException(String.format(errorLiteral, e.getLocalizedMessage()), e);
    }
}
```
Code snippet from `org.owasp.csrfguard.token.TokenUtils`, 
`csrfguard/src/main/java/org/owasp/csrfguard/token/TokenUtils.java`, lines 46 through 54, showing the single 
token-generation entry point passing the configured length through unchanged and catching only exceptions

```java
public TokenBO verifyToken(final HttpServletRequest request, final String resourceIdentifier, final String 
logicalSessionKey, final String masterToken) throws CsrfGuardException {
    final String tokenName = this.csrfGuard.getTokenName();

    final boolean isAjaxRequest = this.csrfGuard.isAjaxEnabled() && CsrfGuardUtils.isAjaxRequest(request);
    final String tokenFromRequest = isAjaxRequest ? request.getHeader(tokenName) : request.getParameter(tokenName);
    final TokenBO tokenBO;
    if (Objects.isNull(tokenFromRequest)) {
        throw new CsrfGuardException(MessageConstants.REQUEST_MISSING_TOKEN_MSG);
    } else {
        tokenBO = this.csrfGuard.isTokenPerPageEnabled() ? verifyPageToken(logicalSessionKey, masterToken, 
tokenFromRequest, resourceIdentifier, isAjaxRequest)
                                                         : verifyMasterToken(masterToken, tokenFromRequest);
    }

    return tokenBO;
}
```
Code snippet from `org.owasp.csrfguard.token.service.TokenService`, 
`csrfguard/src/main/java/org/owasp/csrfguard/token/service/TokenService.java`, lines 225 through 239, showing that only 
a `null` request token is rejected at the presence-check stage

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
`csrfguard/src/main/java/org/owasp/csrfguard/token/service/TokenService.java`, lines 290 through 296, showing the 
equality check that accepts an empty submitted token when the stored token is also empty

Dynamic Exploitation
In the following, `org.owasp.csrfguard.TokenLength` is set to `2147483647` in `Owasp.CsrfGuard.properties` for our 
`csrfguard-test-jsp` deployment.  The request-response pairs demonstrate the issue.

```http
GET /JavaScriptServlet HTTP/1.1
Host: 127.0.0.1:8080
Cookie: JSESSIONID=<<REDACTED -- any valid Tomcat session identifier>>

HTTP/1.1 200 OK
Content-Type: application/x-javascript
...
var masterTokenValue = '';
```
Sample request and response showing the empty master-token value served to the browser by `JavaScriptServlet` after the 
overflow is triggered

```http
POST /HelloServlet?OWASP-CSRFTOKEN= HTTP/1.1
Host: 127.0.0.1:8080
Cookie: JSESSIONID=<<REDACTED -- the same session identifier as above>>
Content-Length: 0

HTTP/1.1 200
Content-Type: text/html;charset=UTF-8

Hello World!
```
Sample request and response showing the forged empty-token request being accepted by the validator and the protected 
servlet executing
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````
