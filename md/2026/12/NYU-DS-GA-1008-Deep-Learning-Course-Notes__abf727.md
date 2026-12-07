---
title: "NYU DS-GA 1008 Deep Learning:  Course Notes"
source: https://tranlynhathao.github.io/blog/2026/nyu-ds-ga-1008-deep-learning/
source_host: tranlynhathao.github.io
clip_date: 2026-12-07T21:16:52+08:00
trace_id: 03437d1c-805e-480b-8199-00bbfe322837
content_hash: 46429a7dd4a0ab2b5a205eb57c6ddc9b6dcedcad7b0ba63f21e48648be40b19b
status: synced
tags: []
series: null
feed_source: Tran Ly Nhat Hao·Android RE
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42f75244-d011-81ec-9785-f08d416e05fb
ioc: null
---

The ninth and last course in the foundations part of this series. NYU's DS-GA 1008 is deep learning taught from Yann LeCun's point of view: energy-based models as the common frame, and joint-embedding and self-supervised methods as the direction of travel. It is the most research-oriented of the nine, and the natural bridge to the representation learning courses later in the series.

## The course

-   **Course:** DS-GA 1008 Deep Learning, NYU Center for Data Science
-   **Instructors:** Yann LeCun and Alfredo Canziani
-   **Offering followed:** Spring 2021
-   **Public material:** YouTube videos of the lectures and practica, slides, written notes for many weeks, Jupyter notebooks
-   **Course page:** [NYU-DLSP21](https://atcold.github.io/NYU-DLSP21/)

## What it covers

The lectures are grouped into eight themes:

1.  **Introduction:** history and resources, gradient descent and backpropagation, modules and architectures.
2.  **Parameter sharing:** recurrent and convolutional nets, ConvNets in practice, natural signals and convolution, vanilla and gated RNNs.
3.  **Energy-based models, foundations:** EBMs, inference and training for latent-variable EBMs.
4.  **Energy-based models, advanced.**
5.  **Associative memories.**
6.  **Graphs.**
7.  **Control.**
8.  **Optimisation.**

The weekly notes add autoencoders and generative models, self-supervised learning in computer vision, speech recognition with graph transformer networks, low-resource machine translation, and joint embedding methods, both contrastive and regularised.

## Why it is in the foundations

Most deep learning courses present losses one model at a time. Here they are all energies to be shaped, which makes contrastive, regularised and generative methods comparable within one frame, and that frame underlies current self-supervised learning.

## How I will work through it

1.  **Lectures.** Watch the lectures theme by theme, with the practica.
2.  **Derivations.** Work through the energy-based view of familiar losses (cross-entropy, contrastive, VAE) as the lectures present it.
3.  **Implementation.** Run and modify the notebooks, then implement one contrastive and one regularised joint-embedding method on a small dataset.
4.  **Papers.** Read the papers behind theme 4 and the joint-embedding weeks, starting with LeCun et al.'s tutorial on energy-based learning (2006) and Barlow Twins (Zbontar et al., 2021).
5.  **Connection to research.** Connect the joint-embedding material to my [contrastive learning post](https://tranlynhathao.github.io/blog/2026/contrastive-learning-intuition/) and to the representation learning courses later in the series.

## Notes

> ##### NOTE
> 
> Not started yet. Notes on each lecture will be added here as I work through the course.
