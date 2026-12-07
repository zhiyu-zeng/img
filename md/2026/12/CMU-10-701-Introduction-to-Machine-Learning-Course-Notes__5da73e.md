---
title: "CMU 10-701 Introduction to Machine Learning:  Course Notes"
source: https://tranlynhathao.github.io/blog/2026/cmu-10-701-introduction-to-machine-learning/
source_host: tranlynhathao.github.io
clip_date: 2026-12-07T17:16:45+08:00
trace_id: 06abd2ef-68ba-4007-89bd-0bfbca175254
content_hash: 998c528de5e69f5f1ab7823e8dfba2b8b116de7736175bfcaef2aaefe5922e10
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
notion_page_id: 42f75244-d011-8169-bd18-c2f497b8a659
ioc: null
---

The fifth course in the foundations part of this series. 10-701 is Carnegie Mellon's introduction to machine learning for PhD students, and its Fall 2026 syllabus runs from decision trees to transformers, policy gradients and learning theory in one semester. I take it after CS229 as a second, more current pass over the same ground.

## The course

-   **Course:** 10-701 Introduction to Machine Learning, Carnegie Mellon University
-   **Instructor:** Geoff Gordon
-   **Offering followed:** Fall 2026
-   **Public material:** lecture slides on the course site; homework handouts are posted there too; recordings are on Canvas for enrolled students
-   **Audience:** designed for PhD students; the master's-level course is 10-601
-   **Course page:** [10-701.github.io](https://10-701.github.io/)

## What it covers

The Fall 2026 lecture schedule:

-   machine learning as function approximation, generalization and overfitting;
-   decision trees, k-nearest neighbours and model selection;
-   maximum likelihood and MAP estimation, linear regression, optimization for ML;
-   linear separators, logistic regression and naive Bayes;
-   MLPs, backpropagation and automatic differentiation, CNNs;
-   sequence models and RNNs, tokens and embeddings, attention and transformers, working with large models;
-   reinforcement learning fundamentals, policy gradients and actor-critic methods;
-   learning theory (two lectures);
-   autoencoders, clustering and dimensionality reduction;
-   ensembles and the bootstrap, boosting, SVMs and duality.

One of the stated learning outcomes is to analyse the literature of a recent research area and identify future lines of inquiry, which is the habit this series is meant to build.

## Why it is in the foundations

It ties the classical material to the models in current use within one course, and its learning theory and RL lectures give a second view of topics CS229 treats briefly.

## How I will work through it

1.  **Lectures.** Read the slides in schedule order, concentrating on the lectures with no counterpart in CS229: tokens and embeddings, transformers, working with large models, policy gradients.
2.  **Derivations.** Work through backpropagation and automatic differentiation in full, and the two learning theory lectures.
3.  **Implementation.** Write a small reverse-mode autodiff in Python and use it to train an MLP.
4.  **Homework.** Do the homework handouts that are posted publicly.
5.  **Connection to research.** Pick the recent research area the course points to and write it up as a short literature note.

## Notes

> ##### NOTE
> 
> Not started yet. Notes on each lecture will be added here as I work through the course.
