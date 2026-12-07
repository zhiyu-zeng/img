---
title: "Stanford EE364A Convex Optimization I:  Course Notes"
source: https://tranlynhathao.github.io/blog/2026/stanford-ee364a-convex-optimization/
source_host: tranlynhathao.github.io
clip_date: 2026-12-07T14:17:06+08:00
trace_id: 4bf31609-5512-4e32-bdc7-7ae4556180c9
content_hash: 35c83dcc93f50d8462b3afdc2af2fce61716d032758d62f8cf60b30542d09347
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
notion_page_id: 42f75244-d011-8141-b27e-ea8635698128
ioc: null
---

The second course in the foundations part of this series. Training a model is an optimization problem, and convex optimization is the part of the subject where the theory is complete: optimality conditions, duality and algorithms with guarantees. Deep learning is not convex, but its vocabulary (Lagrangians, dual problems, KKT conditions, Newton steps) comes from here.

## The course

-   **Course:** EE364A Convex Optimization I, Stanford (same as CME364A)
-   **Instructor:** Prof. Stephen Boyd
-   **Offering followed:** the recorded lectures on Stanford Engineering Everywhere (SEE)
-   **Public material:** 19 lecture videos with transcripts, lecture slides, homework, review session notes
-   **Textbook:** Boyd and Vandenberghe, *Convex Optimization* (Cambridge University Press, 2004), free online
-   **Prerequisite:** good knowledge of linear algebra; numerical computing and optimization help but are not required
-   **Course pages:** [EE364A on SEE](https://see.stanford.edu/Course/EE364A), [current offering](https://web.stanford.edu/class/ee364a/)

The course is still taught: in the Summer quarter of 2025-2026 by Logan Bell and Nikhil Devanathan, with recordings for enrolled students only. The SEE recording is Boyd's own, and it is the one I will follow.

## What it covers

The lecture notes on SEE run in this order:

-   convex sets and convex functions;
-   convex optimization problems: linear, quadratic and semidefinite programs, and others;
-   duality, optimality conditions and theorems of alternatives;
-   approximation and fitting, statistical estimation and geometric problems;
-   numerical linear algebra background;
-   unconstrained and equality-constrained minimization (gradient and Newton methods);
-   interior-point methods.

Modelling is done in a disciplined convex programming tool: CVX in the recorded offering, [CVXPY](https://www.cvxpy.org/) in the current one.

## Why it is in the foundations

Support vector machines, the lasso, logistic regression and maximum likelihood for exponential families are convex problems, and their dual forms explain why kernels work and when a solution is sparse. Results on the convergence of gradient methods are also stated first for convex functions.

## How I will work through it

1.  **Lectures.** Follow the 19 lectures with chapters 1 to 11 of the book.
2.  **Derivations.** Derive the dual of the lasso, the soft-margin SVM and logistic regression, and write out the KKT conditions for each.
3.  **Implementation.** Implement gradient descent, Newton's method with backtracking line search and a basic barrier method, and compare them with CVXPY on the same problems.
4.  **Homework.** Work the posted homework, starting with the exercises from the book.
5.  **Connection to research.** Note which guarantees survive without convexity, as a bridge to the nonconvex optimization courses later in the series.

## Notes

> ##### NOTE
> 
> Not started yet. Notes on each lecture will be added here as I work through the course.
