---
title: "Berkeley CS189/289A Introduction to Machine Learning:  Course Notes"
source: https://tranlynhathao.github.io/blog/2026/berkeley-cs189-introduction-to-machine-learning/
source_host: tranlynhathao.github.io
clip_date: 2026-12-07T18:16:46+08:00
trace_id: 0f6aa36c-4784-4a1d-a1c4-e16919ec6e35
content_hash: b2712ad37ceaee1526db13bda6507db5dc172aa8cc0fccc6364ead5e808703a2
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
notion_page_id: 42f75244-d011-8147-a36d-f5642a34c3b0
ioc: null
---

The sixth course in the foundations part of this series. Berkeley's CS189/289A has two recent offerings that are almost different courses: Jonathan Shewchuk's, built around classical methods and his well-known lecture notes, and the Fall 2026 offering, which runs from the same foundations to transformers, post-training and diffusion. I will use both.

## The course

-   **Course:** CS189/289A Introduction to Machine Learning, UC Berkeley
-   **Offerings followed:** Spring 2025, Jonathan Shewchuk; Fall 2026, Narges Norouzi and Joseph Gonzalez
-   **Public material:** Spring 2025: lecture notes and screencasts on Shewchuk's course page; Fall 2026: lecture pages, discussions and a student [GitHub repository](https://github.com/BerkeleyML/fa26-student)
-   **Prerequisites:** multivariable calculus (MATH 53), linear algebra (MATH 54), probability and discrete mathematics (COMPSCI 70), and Python
-   **Course pages:** [Shewchuk's Spring 2025 page](https://people.eecs.berkeley.edu/~jrs/189/), [Fall 2026 site](https://eecs189.org/)

## What it covers

**Spring 2025 (Shewchuk):** classification with perceptrons, SVMs, Gaussian discriminant analysis (LDA and QDA), logistic regression, decision trees, neural networks and convolutional networks, boosting and nearest neighbour search; regression with least squares, polynomial and ridge regression and the lasso; maximum likelihood density estimation; PCA and random projection; k-means and hierarchical clustering.

**Fall 2026:** problem framing, k-nearest neighbours and k-means, dimensionality reduction, density estimation and Gaussian mixtures, linear and logistic regression, the bias-variance trade-off and regularization, gradient descent, five lectures on neural networks (backpropagation, PyTorch, initialization, normalization, CNNs), transformers and LLMs, pre-training and post-training, from REINFORCE to GRPO, text generation, test-time compute and agents, diffusion, and self-supervised learning.

## Why it is in the foundations

Shewchuk's notes are among the clearest treatments of the geometry of classical methods (decision boundaries, the SVM margin, anisotropic Gaussians), and the Fall 2026 lectures reach topics such as GRPO and test-time compute that the other introductory courses in this list stop short of.

## How I will work through it

1.  **Lectures.** Read Shewchuk's notes for the classical half and the Fall 2026 lectures for the second half, from transformers onwards.
2.  **Derivations.** Derive LDA and QDA from Gaussian class conditionals and compare their decision boundaries with logistic regression's; derive the policy gradient up to GRPO's objective.
3.  **Implementation.** Use the Fall 2026 student repository for the assignments that are released there.
4.  **Papers.** Read the GRPO paper (Shao et al., 2024) and one diffusion paper alongside the matching lectures.
5.  **Connection to research.** Note where the Fall 2026 lectures end and which later course in the series continues each topic.

## Notes

> ##### NOTE
> 
> Not started yet. Notes on each lecture will be added here as I work through the course.
