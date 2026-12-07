---
title: "Stanford CS229 Machine Learning:  Course Notes"
source: https://tranlynhathao.github.io/blog/2026/stanford-cs229-machine-learning/
source_host: tranlynhathao.github.io
clip_date: 2026-12-07T16:17:10+08:00
trace_id: c88245f3-61ca-47ad-b48a-51b48ae12acc
content_hash: feb9fc77bee999946c783f0a9c667caaae79cfc4b43cf4548965f218675c8d0d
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
notion_page_id: 42f75244-d011-81f9-be9b-c416100b1345
ioc: null
---

The fourth course in the foundations part of this series, and the centre of it. CS229 covers the same ground as the Machine Learning Specialization with the derivations in the main line: generative and discriminative models, kernels, learning theory and the start of reinforcement learning. It is the course the research papers in later posts assume.

## The course

-   **Course:** CS229 Machine Learning, Stanford
-   **Offering followed:** Autumn 2018 lectures by Andrew Ng, on YouTube, with the current course notes
-   **Current offering:** Summer 2026, taught by Jehangir Amjad and Anand Avati; its documents are for Stanford affiliates only
-   **Public material:** the [lecture playlist](https://www.youtube.com/playlist?list=PLoROMvodv4rMiGQp3WXShtMGgzqpfVfbU), the [main notes (PDF)](https://cs229.stanford.edu/main_notes.pdf)
-   **Prerequisites:** Python and NumPy at the level of CS106A/B, probability at the level of CS109, multivariable calculus and linear algebra at the level of MATH51
-   **Course page:** [cs229.stanford.edu](https://cs229.stanford.edu/)

## What it covers

From the course description:

-   **supervised learning:** generative learning, parametric and non-parametric learning, neural networks;
-   **unsupervised learning:** clustering and dimensionality reduction;
-   **learning theory:** the bias-variance trade-off and practical advice;
-   **reinforcement learning** and adaptive control.

## Why it is in the foundations

It is where linear algebra, probability and optimization from the first two posts turn into learning algorithms, and where those algorithms get the analysis (maximum likelihood, the exponential family, kernels, generalization) that later courses take as known.

## How I will work through it

1.  **Lectures.** Watch the Autumn 2018 lectures alongside the matching sections of the main notes.
2.  **Derivations.** Rederive the generalized linear model from the exponential family, Gaussian discriminant analysis against logistic regression, the SVM dual with kernels, and EM for mixtures of Gaussians.
3.  **Implementation.** Implement each of those in NumPy from the derivation, without libraries beyond NumPy.
4.  **Papers.** Read the classic paper behind one topic per block of lectures, starting with the EM paper of Dempster, Laird and Rubin (1977).
5.  **Connection to research.** End with one limitation or open question per topic that a later course in the series takes up.

## Notes

> ##### NOTE
> 
> Not started yet. Notes on each lecture will be added here as I work through the course.
