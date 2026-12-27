---
title: How do we get a function out of data?
source: https://blog.azzahid.com/posts/how-machines-learn/
source_host: blog.azzahid.com
clip_date: 2026-12-28T06:18:55+08:00
trace_id: e2844c8a-4af0-45eb-b290-f70bbf05e57f
content_hash: 0801a015345e44b23d6bd2e6ee32b5ddf024777e46370b246e292e5bfee41bce
status: synced
tags: []
series: null
feed_source: Zahid·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 44375244-d011-8154-b340-eac939506281
ioc: null
---

Here is how I think about machine learning, from a very high level.

Let’s say I’m looking at a landscape. There are mountains, trees, a river going through the middle of it, clouds, shadows. Now, if I asked you to describe that whole scene to me mathematically, how would you go about doing it?

Maybe you could come up with one big mathematical function that would reproduce the image I’m looking at. But how many functions would you need to describe everything that’s going on in that scene? And say you’ve managed to do all that. If I walk a little to my left, can you tell me what I’m going to see now?

There’s a difference between describing what I saw and knowing enough about what I was looking at to tell me what I would see if I moved.

Now, can everything in the universe, including all the concepts we’ve come up with, be described mathematically? I don’t know. But even if we assume for a moment that it can, we still have an issue.

**How do we come up with the mathematics that describes it?**

Well, in a lot of cases, we don’t know how to do that exactly.

So we approximate.

And how do we do that, you would ask?

By using whatever data is available to us.

## Let’s just take the mountain

Forget about the trees, the river and everything else for a minute. Let’s take the outline of that mountain against the sky.

Say I give you a position along that outline, from left to right, and you give me the height of the mountain at that position.

We could write that as:

h = f(x)

Now, all I’ve really done here is give a name to something I don’t know how to calculate.

I know what *x* is. I know what I want *h* to be. What I don’t know is what goes inside that function to take me from one to the other.

So we go out and measure the height at 17 different positions. We take those measurements, plot them on a graph and, sure enough, we can already make out the shape of the mountain.

But say I put my finger somewhere **between** two of those points and ask you how high the mountain is there.

What would you do?

[![Seventeen heights form two peaks. The height at 7.5 is unknown.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a28993dfe5ac5363.svg)](https://blog.azzahid.com/assets/img/posts/how-machines-learn/samples.svg) *Where would you put the next dot? These 17 heights are illustrative, in arbitrary units.*

You’d probably look at the points around my finger, imagine how the outline would go from one point to the next and give me a rough estimate.

Now, here’s the part I find interesting. Somewhere in the process of answering my question, you’ve come up with a way of giving me the height at a position I never gave you any data for.

How do we get a machine to do that?

## We need something we can mould

We could get the computer to try different mathematical symbols, put them together in different ways and see which expression comes close to describing our data. There’s actually a whole area of machine learning called *symbolic regression* that does just that.

But think about how many ways we could put those symbols together. Where do we even start?

Well, what if we decide on some of the structure beforehand and leave placeholders for the parts we don’t know?

Take something as simple as:

f(x) = ax + b

We have two placeholders, *a* and *b*. Change one and the line tilts. Change the other and the whole line moves up or down.

Those placeholders are what we call **parameters**.

Now, I could sit here for the rest of my life changing those two numbers and I’d never get a mountain out of that equation. Whatever numbers I put in, I’m always going to get a straight line.

So the structure we choose matters.

Let’s look at our 17 points again. There seem to be two hills, one on the left and a taller one on the right. What if, instead of starting with a straight line, we start with two hill-shaped functions?

Let’s call them *L(x)* and *R(x)*. We’ll decide where each hill sits and how wide it is, but leave its height adjustable.

f(x) = base height + aL(x) + bR(x)

We still have just two numbers to play with. Only now, when I change *a*, the hill on the left grows or shrinks. When I change *b*, the one on the right does.

We’ve given ourselves something we can actually mould into a shape resembling the mountain.

But hold on. I looked at the data, decided there were two hills, decided where to put them and even decided how wide they should be. **I’ve done quite a bit of the work myself.**

What if I didn’t know what shapes to start with?

We could make the positions and widths adjustable as well. We could use more of these little functions, combine their outputs and feed the results into another set of functions.

This is one way to arrive at the idea of a neural network. In fact, our little two-hill model is already a simple example of one. Each hill responds to the position we give it, and the output combines those responses using the weights *a* and *b*.

With enough units and suitable nonlinear functions, a neural network can approximate any continuous function on a closed, bounded interval as closely as we like. That’s one version of what’s called the *universal approximation theorem*.

Which sounds great, until you realise we’ve only established that somewhere there’s a configuration of those placeholders that can do what we want.

How on earth do we find it?

## Let’s think about it differently

Imagine an empty space with two dimensions. Let’s put *a* on one axis and *b* on the other.

Pick a point. Any point.

That point gives us two numbers. Put those numbers into our model and out comes an entire curve. Move the point a little and the shape of the curve changes.

Now we have two different spaces, and it’s worth stopping here for a second because it’s very easy to mix them up.

On our first graph, a point represents **one measurement of the mountain**.

On our second graph, a point represents **one possible description of the entire mountain outline**.

The first is our *data space*. The second is our *parameter space*.

If we had a million adjustable numbers, we could think of each configuration as a single point in a million-dimensional space. We can arrange those numbers in matrices to make the calculations convenient. We don’t have to be able to visualise a million dimensions to do the maths.

But we’re still left with the same question. Out of all the points in that space, which one do we want?

Well, let’s pick one and see how wrong we are.

## We’ve just created another landscape

We take our first guess at *a* and *b*, go back to the 17 positions where we measured the mountain and ask our model what it thinks the height is at each of those positions.

Now we have two heights at each position. One we measured and one we calculated.

Take the difference between the two. Square it so that being too high in one place doesn’t cancel out being too low somewhere else. Do that for all 17 positions and take the average.

We’ve managed to describe how wrong our entire curve is with a single number.

We call that number the **loss**. The particular way we calculated it is called *mean squared error*.

Now imagine taking that number and using it as the height of the point we picked in parameter space. Imagine doing the same for every other point.

What do we end up with?

Another landscape.

Only this time, height has an entirely different meaning. On the original mountain, height tells us how far up the ridge goes. On this new landscape, height tells us how wrong our description of that ridge is.

And now we have a very different problem to solve.

**To figure out how high the mountain is, we’re looking for a way downhill.**

## But we can’t see the whole landscape

Imagine standing somewhere on that second landscape in thick fog. You can’t see where the lowest point is. You can, however, feel which way the ground slopes underneath your feet.

We can do something similar mathematically.

If I increase *a* ever so slightly, does the loss go up or down? And by how much? What if I do the same with *b*?

Calculus gives us a way to work out those rates of change. Each one is a *partial derivative*. Put them together and we have what’s called the **gradient**.

The gradient points in the direction of steepest local increase in loss. So we take a small step in the opposite direction.

How small? Well, that’s another decision we have to make. The number we use to scale the step is called the *learning rate*. Make it too small and we could be there for a very long time. Make it too large and we might jump right across the valley and end up somewhere worse.

Once we’ve moved, we’re standing at a different point. That means we have different values for *a* and *b*, which means we now have a slightly different description of our mountain.

So we calculate the loss again, work out which way is downhill from here and take another step.

That’s **gradient descent**.

[![Steps from (0.75, 0.15) move towards the centre of nested loss contours.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5e43a7563918bb4a.svg)](https://blog.azzahid.com/assets/img/posts/how-machines-learn/descent.svg) *Each dot on this map gives us a whole curve. Each green line connects curves with the same loss. The red steps take us downhill.*

Now imagine doing this with a network where a weight we changed early on affects a whole bunch of calculations further down the line. How do we work out what that little change would do to the final loss?

We follow those calculations backwards, starting with the loss, and use the chain rule from calculus to work out how sensitive the loss is to each weight. That’s **backpropagation**.

Backpropagation gives us the gradient. Gradient descent uses it to adjust the weights. Going through that process over and over again is how we train this model.

On a more complicated landscape we might settle in a valley while there’s a much lower one somewhere else. But let’s say we’re lucky. We find the lowest point possible. In fact, let’s go even further and say we’ve found a function that gives us absolutely no error on any of our measurements.

Have we figured out the shape of the mountain?

## Here’s the problem

Say I give you the following data:

| Input | Output |
| --- | --- |
| 1   | 2   |
| 2   | 4   |
| 3   | 6   |
| 4   | 8   |

What’s the function?

You’d probably say:

f(x) = 2x

Fair enough. What about this one?

g(x) = 2x + (x − 1) (x − 2) (x − 3) (x − 4)

Put in any of the four numbers I gave you. One of those brackets will always be zero, the entire product disappears and we’re left with *2x*.

Both functions are perfectly consistent with everything we’ve observed so far.

Now put in 5.

The first function gives us 10. The second gives us 34.

[![Both curves pass through the four known points and split sharply at input five.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/57123a200750a5de.svg)](https://blog.azzahid.com/assets/img/posts/how-machines-learn/predictions.svg) *The straight line and the red curve both get all four answers right.*

Which one is right?

And more importantly, **why were we so comfortable saying 10 before we’d even seen the second function?**

Somewhere along the way we made an assumption. We expected the simple pattern we’d seen so far to continue. Nothing in those four observations, on their own, told us it had to.

We did exactly the same thing when we looked at the mountain and decided to start with two smooth hills. We were making an assumption about what was likely to happen in the gaps between our measurements.

The preferences we bring to the problem when the data alone can’t settle it are called our *inductive bias*.

And those preferences can be useful. Say one of our height measurements was a little off. A sufficiently flexible model could put a tiny peak in the mountain just to make sure it passes through that one point. As far as our loss is concerned, we’ve improved the model. As far as the actual mountain is concerned, we’ve just invented a peak.

That’s how we can end up *overfitting*.

So we go back to the mountain and measure the height at some new positions. We keep those measurements out of the training process and see how well our model predicts them. How well it works on new observations is what we mean by *generalization*.

## Now, what did we actually manage to do?

Let’s go back to that landscape I was talking about in the beginning.

Say I take the mountain out of that scene. I give you those 17 measurements and ask you to put it back.

Well, you’d ask me, how am I supposed to put a whole mountain back with just 17 points? And you’d be right. For all you know, there could be another peak in between two of those points. I could have measured the height on either side of it and missed the whole thing.

But say I give you the function we just came up with. Now you can go from left to right, ask it for the height at as many places as you want and draw something that looks very similar to the outline we started off with.

Now, where did we get all those other heights from? I never gave them to you.

And remember, what do we mean by a function here? It’s just a different way of representing that aspect of reality we were interested in. In our case, the shape of the mountain as we see it from here.

We had an issue putting that into a formula ourselves. So we said, well, let’s leave certain things in that formula as placeholders and see if we can use whatever data is available to us to figure out what to put in there.

In our little example, after going up and down looking for a better configuration, we ended up putting roughly 0.42 in one place and 0.69 in the other.

[![A smooth curve follows both peaks, missing some dots slightly.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/546c6bf289cae035.svg)](https://blog.azzahid.com/assets/img/posts/how-machines-learn/fit.svg) *With a = 0.42 and b = 0.69, we can ask for a height anywhere along the curve.*

Now, if I just gave you 0.42 and 0.69, what would you do with them?

Absolutely nothing, as far as describing this mountain is concerned. They only mean something because of where we put them and what we decided those placeholders could change.

So when I say we extract a function from the data, that’s what I mean. We came up with something we could mould. How we could mould it was already built into it. We used the data to figure out how to mould it into something that would describe, as closely as we could manage, what we were looking at.

And here’s the part I find interesting. I can tell you **exactly** how our function came up with the height at a place we never measured. I still can’t tell you **exactly** how high the mountain is there.

We’ve managed to come up with a precise way of describing an approximation.

And all this while, we’ve been standing in the same place looking at the same mountain.

Now let me walk a little to my left.

Remember that peak we could have missed? From here I can see it sticking out from behind the other one. What do I change in those two placeholders to make a third peak appear?

I can go up and down that space for as long as I want. I never gave myself a way to put a third hill there.

So now we’re back to the question we started off with. What aspect of reality am I trying to describe? What data do I have available to me? And what would I need to come up with that I could mould into something that describes it?
