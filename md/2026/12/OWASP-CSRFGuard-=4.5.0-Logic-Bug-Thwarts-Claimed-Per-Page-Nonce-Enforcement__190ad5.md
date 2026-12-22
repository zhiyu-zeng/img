---
title: OWASP CSRFGuard <=4.5.0 Logic Bug Thwarts Claimed Per-Page Nonce Enforcement
source: https://seclists.org/fulldisclosure/2026/Dec/54
source_host: seclists.org
clip_date: 2026-12-22T15:31:50+08:00
trace_id: e3039eeb-7223-484b-a351-678b2ee43b2b
content_hash: 196a7fb6005dd6c6d7c99c2017a799f4846b749ff4a72b01f1d91f919a89b6e7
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
notion_page_id: 43e75244-d011-817a-b2af-fd7ded57aaed
ioc: null
---

## Full Disclosure mailing list archives

## OWASP CSRFGuard <=4.5.0 Logic Bug Thwarts Claimed Per-Page Nonce Enforcement

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Fri, 18 Dec 2026 10:52:40 +0000  

* * *

````swift
CSRFGuard versions 4.5.0 and below (as well as the current snapshot) include a logic bug such that per-page nonce 
enforcement can be bypassed, incorrectly accepting the cross-site request forgery (CSRF) master token when processing 
the `OWASP-CSRFTOKEN` header on protected asynchronous JavaScript and extensible markup language (AJAX) requests for 
any resource whose stored page token has aged past the configured tolerance window.

Impact
An attacker holding the master token alone -- which our other advisories from today demonstrate is a trivial matter to 
obtain -- can execute validated state-changing requests against per-page-protected endpoints once their tokens have 
aged out, rather than only against master-token-only (non-`TokenPerPage`) endpoints as is intended.  The practical 
reach of this vulnerability is narrowed by three concurrent preconditions -- `Ajax` support must be enabled 
(`org.owasp.csrfguard.Ajax=true`), `TokenPerPage` must be enabled with pre-creation disabled 
(`org.owasp.csrfguard.TokenPerPage=true` and `org.owasp.csrfguard.TokenPerPagePrecreate=false`), and the attacker must 
already hold the master token -- and forcing the mismatch cross-origin additionally requires a permissive cross-origin 
resource sharing (CORS) configuration on the target origin whose preflight `OPTIONS` response clears the custom 
`X-Requested-With` header (used by CSRFGuard to classify traffic as AJAX) alongside `OWASP-CSRFTOKEN` if the token is 
supplied via header rather than request parameter (note that methods exist to exploit misconfigurations, such as weaker 
CORS policies on 4xx/5xx preflight responses, which can clear the browser's preflight check even when 2xx/3xx responses 
advertise a stricter policy, which is why it is vital that information systems advertise a consistent CORS policy 
across status codes).  Regardless, given the conditions, it should be noted that this advisory demonstrates weaknesses 
within the information system, itself, and should be taken as another example of wounded, incomplete, incorrect, and 
unintended behaviour within the library that further degrades its protective qualities, not as a standalone, complete 
CSRF bypass even though it can be easily chained with the other advisories to provide as such.

Examples
For the sake of brevity, given the number of other advisories (and much higher severity) that we have issued today 
against this system, we will simply explore the faulty code and leave the rest as an exercise for the reader.

The Code
`TokenService`'s `initIsWithinTimeTolerance` is intended to cover a brief interval immediately following page-token 
creation in which an AJAX client may still be in flight with the prior token value, supposedly returning `true` while 
the token's lifetime remains within the configured tolerance window.  The method, however, returns `true` only when 
`creationTime + tolerance` already lies before `LocalDateTime.now()` -- once the tolerance has already elapsed and the 
stored token is stale -- it is `false` for a token that was just minted.  The returned value is therefore inverted 
relative to the documented contract, and the method's own name -- `initIsWithinTimeTolerance` -- reads as an assertion 
about being within the window even though the implementation gates on having passed it.

When the submitted token does not equal the stored page token, `TokenService.verifyPageToken` first consults 
`initIsWithinTimeTolerance`.  Whenever `initIsWithinTimeTolerance` returns `true`, the mismatched submission is sent to 
`verifyMasterToken`, which accepts the submission if it equals the session master token and otherwise raises 
`CsrfGuardException(MISMATCH_MASTER_TOKEN_MSG)`, but since said call does so incorrectly, the fallback path is reached 
by every stale page token on an AJAX request, which is the opposite of the narrow, time-boxed exception the surrounding 
Javadoc describes.  Notably, the adjacent reject path also carries an unresolved `TODO Is this necessary?` comment 
regarding manual master- and page-token rotation prior to throwing `CsrfGuardException`, further underscoring the 
fragility of the token-validation state machine in question.

Importantly, `CsrfValidator.isTokenValidInRequest` resolves the session's master token and hands it unconditionally to 
`TokenService.verifyToken`, which, in turn, dispatches to `verifyPageToken` whenever `TokenPerPage` is enabled.  Every 
protected AJAX request targeting an existing, mismatched page token, therefore, reaches the inverted fallback with a 
live master-token comparison target already bound, so no additional discovery or transformation is required of the 
malicious party beyond holding the master-token value and exercising the defective branch.

```java
/**
* The race condition only happens in case of AJAX requests when the token pre-creation is not enabled.
* NOTE: If the combination of the Token Rotation and AJAX support will be implemented, this logic must also be adjusted.
* @return true if the page token creation is within the configured time tolerance and the application should also 
accept the master token for validation
*/
private boolean initIsWithinTimeTolerance(final CsrfGuard csrfGuard, final boolean isAjaxRequest, final PageTokenValue 
tokenTimedPageToken) {
    return isAjaxRequest
           && !csrfGuard.isTokenPerPagePrecreate()
           && 
tokenTimedPageToken.getCreationTime().plus(this.csrfGuard.getPageTokenSynchronizationTolerance()).isBefore(LocalDateTime.now());
}
```
Code snippet from `org.owasp.csrfguard.token.service.TokenService`, 
`csrfguard/src/main/java/org/owasp/csrfguard/token/service/TokenService.java`, lines 279-288, showing the inverted 
`isBefore` comparison whose Boolean evaluates `true` precisely when the token has aged past the tolerance window rather 
than lying within it

```java
private TokenBO verifyPageToken(final String logicalSessionKey, final String masterToken, final String 
tokenFromRequest, final String requestURI, final boolean isAjaxRequest) throws CsrfGuardException {
    final TokenHolder tokenHolder = this.csrfGuard.getTokenHolder();

    final Token token = tokenHolder.getToken(logicalSessionKey);
    final PageTokenValue timedPageToken = token.getTimedPageToken(requestURI);

    final TokenBO tokenBO;
    if (timedPageToken == null) {
        /* if there is no token for the current resource, create it and the rely on the master token for validation */
        final String newPageToken = TokenUtils.generateRandomToken();
        tokenHolder.setPageToken(logicalSessionKey, requestURI, newPageToken);

        tokenBO = verifyMasterToken(masterToken, tokenFromRequest).setUpdatedPageToken(requestURI, newPageToken);
    } else {
        final String pageToken = timedPageToken.getValue();
        if (pageToken.equals(tokenFromRequest)) {
            tokenBO = new TokenBO().setUsedPageToken(tokenFromRequest);
        } else if (initIsWithinTimeTolerance(this.csrfGuard, isAjaxRequest, timedPageToken)) {
            tokenBO = verifyMasterToken(masterToken, tokenFromRequest).setUpdatedPageToken(requestURI, pageToken);
        } else {
            /* TODO Is this necessary? If the Rotate action is registered, the exception handler will call it and 
re-generate the tokens */
            if (masterToken.equals(pageToken)) {
                tokenHolder.setMasterToken(logicalSessionKey, TokenUtils.generateRandomToken());
            }

            tokenHolder.regenerateUsedPageToken(logicalSessionKey, tokenFromRequest, TokenUtils::generateRandomToken);

            throw new CsrfGuardException(MessageConstants.MISMATCH_PAGE_TOKEN_MSG);
        }
    }
    return tokenBO;
}
```
Code snippet from `org.owasp.csrfguard.token.service.TokenService`, 
`csrfguard/src/main/java/org/owasp/csrfguard/token/service/TokenService.java`, lines 246-277, showing the 
mismatched-token branch at line 263 that defers to the inverted time-tolerance predicate before accepting the master 
token in place of the stored page token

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
```
Code snippet from `org.owasp.csrfguard.CsrfValidator`, 
`csrfguard/src/main/java/org/owasp/csrfguard/CsrfValidator.java`, lines 195-208, showing the session master token being 
resolved and passed into `TokenService.verifyToken` for every protected request

Recommended Mitigations
While it should be obvious that the OWASP CSRFGuard contains a number of fundamental flaws, those continuing to 
leverage it while this remains unpatched should enable page-token pre-creation 
(`org.owasp.csrfguard.TokenPerPagePrecreate=true`, alongside the corresponding `org.owasp.csrfguard.page.*` 
definitions) in `Owasp.CsrfGuard.properties`, which causes `initIsWithinTimeTolerance` to short-circuit to `false`.  
Note that you will still be completely vulnerable to the cross-site scripting (XSS) and various CSRF bypasses published 
by us today.  We recommend, however, moving away from this and, frankly, various other OWASP "security projects" due to 
the pervasive security issues therewithin, poor coding standards, and poor review processes.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````
