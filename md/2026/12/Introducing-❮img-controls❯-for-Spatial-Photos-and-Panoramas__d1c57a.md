---
title: Introducing ❮img controls❯ for Spatial Photos and Panoramas
source: https://webkit.org/blog/18691/introducing-img-controls-for-spatial-photos-and-panoramas/
source_host: webkit.org
clip_date: 2026-12-19T08:00:47+08:00
trace_id: 87fa2eb5-b6bc-4551-929e-ddc6f5a4db58
content_hash: 8ef6064137e06aa0774ec340bcf9a9e14cb946e26536e6ccb660961b51dc680c
status: synced
tags: []
series: null
feed_source: WebKit·浏览器引擎
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43b75244-d011-810b-ab6d-cbf9ccdfdfd0
ioc: null
---

Displaying spatial photos and immersive panoramas on the web is a lot easier in visionOS 27. Before, you could put them on a page, but letting visitors actually *experience* them in visionOS as a spatial photo with real depth, or a panorama that wraps around them, used to require a custom button and some JavaScript. In visionOS 27, all it takes is a single HTML attribute that does the right thing everywhere, no JavaScript needed.

Let’s walk through where things stand today, what’s new, and how to use it all in your pages.

## A quick recap: spatial photos and panoramas on the web

Spatial photos can be a beautiful way to relive past memories, or place yourself into a new one with all the depth and dimension of the original experience. They can be captured on supported iPhones or Apple Vision Pro. Similarly, when viewed in visionOS, panorama images have the ability to look far more immersive than anywhere else, taking on giant proportions and wrapping around you in a way that makes you feel like you’re really there.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7b5bad39c06d9694.png)

When you place a spatial photo on a web page on visionOS, it will always appear as a regular 2D image inline. This is in large part for visual comfort reasons, and is consistent with the rest of the platform where images only appear in their spatial presentation when in a 1-up view.

To get the spatial presentation, the `<img>` element needs to enter fullscreen. Once in fullscreen, a spatial photo automatically appears with its spatial properties, and a panorama gets the ability to immersively wrap around the user.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6bfb35d914227b49.png)

## What’s new in visionOS 27

### 1\. The controls attribute on <img>

Until now, if you wanted to offer a spatial photo or immersive panorama on a web page, you had to build your own fullscreen affordance: a button, instructions, and some JavaScript to call `requestFullscreen()`. That worked, but it meant that users on platforms without spatial support saw a button promising something that wouldn’t happen for them.

The new `controls` attribute on `<img>` solves this. It provides a declarative and consistent way to do exactly what it sounds like, and works just like `controls` on `<video>` or `<audio>`:

```html
<img controls src="pano.jpg" alt="View of the valley from the summit">
```

That’s it! When this image is viewed on visionOS, the user automatically gets:

-   A label indicating that the image is a spatial photo or a panorama.
-   A button to view the image in its spatial or immersive presentation.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0737a290cbd5ade5.png)

When viewed on any other platform, or when used on an image that isn’t a spatial photo or panorama, nothing visible happens. You can include `controls` everywhere, and it only does something when there’s something it can do.

This shipped behind an experimental flag in visionOS 2.4. In visionOS 27 it’s enabled by default and it’s now been [standardized into HTML](https://html.spec.whatwg.org/multipage/embedded-content.html#:~:text=The-,controls,-attribute%20is%20a).

#### Serving the right asset at the right size

Panoramas in the immersive presentation are displayed quite large, so you’ll want a high-quality asset available. But you probably don’t want every visitor downloading a huge file just to render a small inline thumbnail.

As always, you can use `<picture>`, `<source>`, and `srcset` to specify multiple sizes and let the browser pick what it needs. When the panorama is viewed immersively, visionOS will automatically reach for the widest available asset. So, we can change the above snippet to:

```html
<img
  controls
  src="pano-small.jpg"
  srcset="pano-small.jpg 1024w,
          pano-medium.jpg 4096w,
          pano-large.jpg 8192w"
  alt="View of the valley from the summit">
```

![View of the valley from the summit](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/25d57c49329bf96c.jpg)

Image with the above HTML snippet. On a Vision Pro running visionOS 27 or later, you should see the interactive controls overlay as in the image above. Try it out!

#### HEIC and fallbacks

Spatial photos use the HEIC filetype. Safari supports displaying HEIC images, but not all browsers do. If you want your page to look right everywhere, use `<picture>` and `<source>` to provide a fallback format:

```html
<picture>
  <source srcset="spatial-photo.heic" type="image/heic">
  <img controls src="spatial-photo-fallback.jpg" alt="A photo of the bridge">
</picture>
```

![A photo of the bridge](https://webkit.org/wp-content/uploads/spatial-photo-fallback.jpg)

![A photo of the bridge](https://webkit.org/wp-content/uploads/spatial-photo.heic)

Spatial photo with the above HTML snippet. On a Vision Pro running visionOS 27 or later, you should see the interactive controls overlay as in the image above. Try it out!

Browsers that understand HEIC will use it and on visionOS it will be presentable as a spatial photo. Everywhere else, the JPEG fallback is used. The `controls` attribute still always goes on the `<img>` element, not on `<picture>` or `<source>`.

Spatial photo with the above HTML snippet. On a Vision Pro running visionOS 27 or later, you should see the interactive controls overlay as in the image above. Try it out!

#### Alt text

To be valid HTML, an `<img>` with the `controls` attribute must also have a non-empty `alt` attribute (which is already best practice for non-decorative images anyway) so don’t forget to include it.

### 2\. Panoramas go straight into the immersive presentation

Previously, calling `requestFullscreen()` on a panorama would bring the image fullscreen, and the user then had to tap an additional button to enter the wraparound immersive view. As of visionOS 27, going fullscreen on a panorama will attempt to put the user directly into the immersive presentation, saving one step for the user.

No code changes are required. If you’re already using `requestFullscreen()` on panorama images, or if you use `controls`, your users will get the more direct experience automatically.

Note: to keep the immersive view looking its best, visionOS waits for the full-resolution asset before wrapping it around the user. If that takes too long, the panorama stays in standard fullscreen, and the button to go immersive appears once the asset is ready, just as before.

### 3\. Available everywhere WebKit is used

Spatial photo and immersive panorama support used to be available only in Safari. As of visionOS 27, all the capabilities mentioned in this article are WebKit features. They work in any app on visionOS that displays web content through a web view with element fullscreen enabled.

If you’re building a visionOS app that shows web content, your users now get the same image experience they’d get in Safari, without any extra work on your part.

## UI Customization

Should you want additional customization of your fullscreen buttons/labels/controls, you can still continue to build your own custom UI. However, it’s important to know that going this way will mean the UI you build will appear on all platforms, including ones without spatial support where the button will simply bring the image into fullscreen.

First, add a spatial or panorama photo to your page. Then, to get the spatial presentation, the `<img>` element needs to enter fullscreen. The element fullscreen API works for this:

```html
<img src="spatial-photo.heic" id="img" alt="A photo of the bridge">
<button id="fullscreen-btn">View Spatial Photo</button>

<script>
  const img = document.getElementById("img");
  const btn = document.getElementById("fullscreen-btn");

  btn.addEventListener('click', function() {
    img.requestFullscreen();
  });
</script>
```

Then, you can customize your own buttons and UI however you want.

A couple of important details:

-   It must be the `<img>` element itself that goes fullscreen, not a wrapping `<div>,` `<figure>`, or `<picture>`. Calling `requestFullscreen()` on a parent won’t trigger the spatial presentation.
-   The fullscreen API works the same way with multiple sources as `controls` do. The widest matching source is still what gets used for the immersive panorama presentation, and the same rules around `<picture>` and `<source>` still apply.

We can’t wait to see what you build!
