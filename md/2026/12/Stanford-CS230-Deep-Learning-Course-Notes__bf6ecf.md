---
title: "Stanford CS230 Deep Learning:  Course Notes"
source: https://tranlynhathao.github.io/blog/2026/stanford-cs230-deep-learning/
source_host: tranlynhathao.github.io
clip_date: 2026-12-07T20:16:50+08:00
trace_id: 9b336296-a83e-4a48-b8a6-dcf0f55fc9aa
content_hash: 9a36548a26c7ba58976fa6aaf34a42a09675440029086bfa71b9cdf80ae8548e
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
notion_page_id: 42f75244-d011-81b0-b467-ce2f3803e31e
ioc: null
---

The eighth course in the foundations part of this series. CS230 is built as a flipped classroom: the core material is the five courses of DeepLearning.AI's Deep Learning Specialization, watched at home, and the weekly lecture covers what the videos treat lightly, along with guest talks. Its emphasis is on building deep learning systems and running projects well.

## The course

-   **Course:** CS230 Deep Learning, Stanford
-   **Instructors:** Andrew Ng and Kian Katanforoosh
-   **Format:** weekly in-person lecture, two modules a week of the [Deep Learning Specialization](https://www.deeplearning.ai/specializations/deep-learning) on Coursera, TA-led sections, a midterm and a final project
-   **Public material:** the Fall 2018 lecture videos on YouTube, linked from the course's lecture page; current recordings are for enrolled students only
-   **Course page:** [cs230.stanford.edu](https://cs230.stanford.edu/)

## What it covers

The course description lists convolutional networks, RNNs and LSTMs, Adam, dropout, batch normalization, and Xavier and He initialization, together with how to lead machine learning projects. All five courses of the Deep Learning Specialization are covered over the quarter, each with weekly videos, quizzes and programming assignments.

## Why it is in the foundations

It is the most practical course of the nine: initialization, normalization, optimizers and the structure of a project are the details that decide whether an experiment works, and the research courses later in the series take them for granted.

## How I will work through it

1.  **Lectures.** Watch the Fall 2018 lectures alongside the Specialization's videos, in the course's order.
2.  **Derivations.** Derive why Xavier and He initialization keep activation variance stable, and what batch normalization does to the gradient.
3.  **Implementation.** Do the Specialization's programming assignments, then rewrite the optimizer and normalization pieces in PyTorch from the equations.
4.  **Papers.** Read the papers behind the techniques the course names: Adam, dropout, batch normalization, and the Glorot and He initialization papers.
5.  **Connection to research.** Plan one small project in the course's project format and keep its write-up for this post.

## Notes

> ##### NOTE
> 
> Not started yet. Notes on each lecture will be added here as I work through the course.
