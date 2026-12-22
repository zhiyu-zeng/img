---
title: How I taught a fly to detect vishing emails
source: https://securelist.com/fruit-fly-connectome-versus-vishing-emails/122441/
source_host: securelist.com
clip_date: 2026-12-22T18:05:55+08:00
trace_id: 257456a5-78d4-419e-8e21-15500268c94d
content_hash: a3cb92ee14a7b2f6f8f9c9ae9bf706c66e90b4a5ef413bc7539c29c764149d0d
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43e75244-d011-8119-a54b-ead76e0c48e5
ioc: null
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bd97b51c23e68e43.jpg)

## Introduction

In September 2026, Google Research [published a report](https://research.google/blog/a-connectomics-milestone-mapping-the-complete-male-fruit-fly-brain/) presenting the outcome of nearly a decade of work: the complete connectome of the Drosophila fruit fly. A connectome is a comprehensive map of neural connections that describes the number of neurons and synapses, as well as the structure of this network. It’s essentially a wiring diagram of the brain, but it doesn’t describe neuron physiology or modulation, so the study shouldn’t be treated as a manual on how a fly’s brain works. Even so, it didn’t take long before the fruit fly was [taught to play](https://www.tomshardware.com/software/programming/google-maps-entire-brain-and-central-nervous-system-of-adult-male-fruit-fly-software-engineers-immediately-make-it-run-doom-ai-powered-3d-model-of-over-166-000-neurons-can-also-play-super-mario-64) DOOM and Super Mario 64, and even to [bet on the stock market](https://www.ibm.com/think/news/fruit-fly-connectome-brain-map-minecraft-doom). As a spam analysis expert, I was primarily interested in whether a fruit fly’s brain could help categorize email threats. I’ll skip ahead and answer that question right away: yes, it can, but with certain caveats. In this post, I’ll explain how I used a fly’s connectome to detect vishing, and why this isn’t the most effective way to protect email.

## Fly vs. toad

To run an experiment like this, we first need to define a dataset. One of the fruit fly’s predators in the food chain is the toad. So I decided to train the Drosophila connectome on TOAD attacks. TOAD (telephone-oriented attack delivery) combines social engineering and phishing techniques, where cybercriminals use various communication channels to get the victim to make a phone call. Let’s look at an email attack as an example. The attacker sends the victim an email that’s styled as a notification from some service and contains a phone number. The user is asked to call this number to resolve an issue: claim a refund, cancel an order, renew a subscription, or the like. During the call, the attacker may trick the victim into giving away their bank card details or persuade them to install software on their device that turns out to be malicious. TOAD attacks are a form of vishing that often relies on mass phishing emails as its delivery vector, which means samples regularly end up in our spam traps. As a result, we’ve collected a corpus large enough to build a dataset.

[![Sample TOAD email](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c6cabf6022f103a7.jpg "fruit-fly-connectome-versus-vishing-emails1")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/20195127/fruit-fly-connectome-versus-vishing-emails1.jpeg)

Sample TOAD email

## Training

Essentially, a connectome can be viewed as a [recurrent neural network](https://en.wikipedia.org/wiki/Recurrent_neural_network) (RNN), which means that the experiment in training a fly’s brain can be treated as a machine learning task. RNNs are often trained using standard backpropagation through time (BPTT). This approach updates the RNN’s preset parameters, including weights, to adjust its computations. However, implementing this algorithm for a small experiment would be too costly and time-consuming, so I decided to try [reservoir computing](https://arxiv.org/html/2412.13212v1) instead. With this approach, the network, that is, the Drosophila connectome, remains fixed, and only one of its components is trained: the readout layer.

A simple example can show the advantage of this approach. Imagine we’re standing by a small pond and throwing stones into it. When a stone hits the water, waves spread across the surface of the pond. The heavier the stone, the bigger the wave. We throw the stones in a certain rhythm, so the waves overlap and form a pattern. Let’s place several water level sensors around the edges of the pond and give the whole system a logical rule: if a sensor reading is above a certain threshold, the stones are being thrown frequently. So, we know nothing about the pond itself, but we’ve learned to read its state from the movement of the waves. Returning to our experiment, let’s map these concepts: the pond in this example is the network of connectome neurons, the stones are words from emails, the waves are the state of the network, the sensors are readout neurons (more on them later), and the rule is logistic regression. When we train an entire RNN, we dig up the pond again every time: we know its size, shape, and depth, and we put up barriers so that the waves spread the way we need them to. As already mentioned, this approach is quite complex and time-consuming, so to save resources, I decided to train only a part of the system rather than all of it, and reservoir computing was perfect for this. Time to assemble the dataset, code the decision logic, and run the model!

## ML model

The Drosophila connectome consists of [166,691 neurons](https://www.biorxiv.org/content/10.1101/2025.10.09.680999v2). Of these, I used only the mushroom body, the structure in the fly’s brain that’s responsible for associative learning. It’s worth noting that the connectome itself doesn’t specify cell types. They’re listed in a separate annotation table in the [FlyWire database](https://flywire.ai/), which contains descriptions of connectome elements and datasets of neurons and synapses. Using this table, I selected three classes of neurons:

|     |     |     |
| --- | --- | --- |
| **Name** | **Count** | **Description** |
| Kenyon cells | 5,177 | Sensory information processing cells; in our case, the primary input |
| MBON | 96  | Mushroom body output neurons |
| DAN | 331 | Dopaminergic neurons, the training signal |

The plan was simple: to replicate the fly’s actual learning circuit. It works as follows. First, olfactory information reaches the Kenyon cells (KCs) from the projection neurons (PNs) of the antennal lobe. These are the main relay neurons of the insect olfactory system, which pass information about odors to the mushroom body. Each KC collects input from a small random set of these neurons. A regulatory mechanism involving APL (anterior paired lateral) neurons then kicks in: it triggers global inhibition that leaves only a few percent of the cells active. The result is a sparse stimulus code, meaning only a small fraction of all neurons respond to each individual signal. During learning, dopaminergic neurons (DANs) modulate KC→MBON synapses, that is, change their strength. As a result, MBON activity comes to encode the valence of the stimulus, which influences whether the fly chooses to approach an object or avoid it. That’s how a fly learns.

We replicated the architecture of this circuit using 5,604 neurons instead of 167,000. Information enters through the Kenyon cells: we input synthetic patterns that mimic signals from olfactory projection neurons. KCs transform input signals into a high-dimensional sparse code with many individual features that make it possible to tell stimuli apart. The output is read from the MBONs. However, the learning mechanism differs from the one described above: the synaptic weights remain fixed, and the network itself forms a reservoir where the computations are performed. Only the readout layer, which takes its data from the MBONs, is trained.

## Initial result

To evaluate the model’s performance, we can define two key questions.

The first question is a practical one: does a connectome-based classifier produce more accurate results than the classical approach? As a baseline for comparing the outputs, I used TF-IDF (term frequency–inverse document frequency) with logistic regression. TF-IDF is a statistical measure of how significant a particular word is relative to all words in a text.

The second question is far more interesting: do we really need a fly’s brain, or is a random graph with the same characteristics enough to solve our task? To answer this question, I added a control model: the same network, but with the connection targets randomly shuffled. It retains all the parameters of the connectome-based model: the number of neurons and synapses, the weight distribution, and the share of inhibitory connections. The only change is what’s connected to what.

Initial results were disappointing.

*Accuracy comparison of three models, first stage ([download](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/20195432/01-en-fly-charts.png))*

The classifier’s accuracy didn’t even reach 0.7, while TF-IDF scored above 0.9. More interestingly still, the randomly rewired graph performed better than the connectome model.

Now let’s compare the time it takes to check a single message: the connectome is hundreds of times slower than TF-IDF.

*Time needed to check one email, three models, ms, first stage ([download](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/20195629/02-en-fly-charts.png))*

A dismal result. But is it really all that bad?

## What’s the problem?

The first version of the model performed poorly for two reasons:

1.  **Narrow MBON bottleneck**. Instead of thousands of features, as with TF-IDF, we get only 192 (96*2). A fly doesn’t need any more than that: “danger or treat” can be encoded in a few bits, but text classification is a slightly more complex task.
2.  **Long email texts**. The reservoir has a fading memory: a word’s contribution decreases roughly geometrically with each subsequent word, and after 20 or 30 words, it becomes negligible in the overall score. For an email of several hundred words, this means that the final score reflects only the nature of the email’s ending, while averaging across the entire sequence blurs individual computations: for example, the beginning of the email can no longer be discerned.

I solved the first problem by adding Kenyon cells to the readout layer. Previously, KCs were only responsible for the sparse representation of input data, but now they also help generate features for the classifier. This gave the model 10,546 features instead of 192 (5,177 KC*2 + 96 MBON*2), which significantly increased detection granularity. Another option was to increase the number of MBONs. However, by doing so, we would have strayed from the original goal of the experiment. Our model would then no longer resemble a real neural map of a fly, since the number of MBONs in the Drosophila connectome is limited.

To solve the second problem, I added windows with mean and max aggregation. Let me explain the windowing approach in more detail.

## Solution: windows

The reservoir reads the email text word by word, and we can calculate how its memory fades using the exponential moving average (EMA) formula. In our context, this is also the difference equation for a discrete-time [leaky integrator](https://en.wikipedia.org/wiki/Leaky_integrator):

```
x(t) = (1−a) * x(t−1) + a * tanh(W·x(t−1) + W_in·u(t) + b)
```

where `a` is the leak rate, `t` is the current step, and `t–1` is the previous step. The `tanh` term is the state update equation of an RNN, in our case an echo state network (ESN), that is, a network with fixed weights. By repeatedly applying `tanh` at each step, the network performs a sequence of nonlinear transformations over time, accumulating the input history in its state.

The typical range for the leak rate is approximately 0.1–0.5, so we can use the middle value of 0.3 for our calculations. Let’s take one neuron and use `f(t)` to denote what the input value dictates to it at step `t` (the `tanh` in the formula). For simplicity, we’ll count each word as one time step. This gives us the following formula:

```
new state = 0.7 * old state + 0.3 * f(input value)
```

Then the decay coefficient for the first word is calculated as follows:

If `f(1)` = 1.0, then `x(1)` = 0.7 \* 0 + 0.3 \* 1.0 = **0.300**

For the second word:

`f(2)` = 0.5; `x(2)` = 0.7 \* 0.300 + 0.3 \* 0.5 = 0.210 + 0.150 = **0.360**

For the third:

`f(3)` = −0.8; `x(3)` = 0.7 \* 0.360 + 0.3 \* (−0.8) = 0.252 − 0.240 = **0.012**

For the fourth:

`f(4)` = 0.0; `x(4)` = 0.7 \* 0.012 + 0.3 \* 0 = **0.008**

With each subsequent step, the first word’s contribution is multiplied by 0.7. The initial contribution of 0.300 drops to 0.210 (70% of the original) at the second step and to 0.147 (49%) at the third. By the twentieth word, it’s just 0.00034.

The general form of the decay formula can be written as follows:

```
x(t) = 0.3 * [ f(t) + 0.7*f(t−1) + 0.49*f(t−2) + 0.343*f(t−3) + … ]
```

In a real check, we need to calculate two time steps per word, that is, multiply not by 0.7 but by 0.49 (0.7 \* (0.7 \* x) = 0.49 \* x). After ten steps, the weight of the first word will already be less than 0.1% of the original, and after twenty, it’ll be negligible. By the end of the calculations, only the bottom of the email will carry any real weight – and that most likely contains a signature and other boilerplate. We could try the opposite and take only the beginning of the email. However, this approach won’t work either: that snippet would only capture a greeting like “Hello Dear How are you?”, which is irrelevant to the experiment.

To solve this problem, I started using windows: I split the email into partially overlapping fragments and ran these windows through the reservoir separately. For small windows, decay isn’t critical: with this approach, the first word in a short segment still carries real weight.

Each window outputs its own features (`f(t)`), which we then analyze using two metrics:

-   **Mean.** If an email looks like business correspondence, the average score across all windows won’t raise any suspicion either. Because the text is divided into smaller parts, the mean value helps assess the overall character of the document.
-   **Maximum across windows.** For each feature, we take its highest value across all windows. The maximum answers the question: “Is there at least one place in the email that raises suspicion?” If four windows are fragments of an email with text about paying for purchases, and the fifth says “call this number to cancel a $100,000 transaction”, the mean will smooth this out, but the maximum will preserve it.

This way, we get twice as many results, which answer two different questions: “What’s the overall nature of the text?” and “Does it contain signs of vishing?”

## Final result

After all the changes and experiments, it finally paid off: the model’s accuracy reached 0.94! That’s on par with the TF-IDF approach and better than the control model with shuffled “wiring”.

*Accuracy comparison of three models, second stageе ([download](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/20200108/03-en-fly-charts.png))*

However, accuracy alone isn’t enough to judge how effective an algorithm is. The optimized model did start producing good results, but we should also consider criteria such as model training time and the time needed to check one email.

*Time needed to train three models, s, second stage ([download](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/20200306/04-en-fly-charts.png))*

*Time needed to check one email, three models, ms, second stage ([download](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/20200416/05-en-fly-charts.png))*

Given the unconventional nature of our experiment, training time isn’t that critical and it can lag behind that of the traditional TF-IDF approach. Check time, however, is crucial when it comes to detecting TOAD attacks, and this is where our model underperforms. In practice, at a scale of hundreds of thousands of emails, a scanning speed orders of magnitude slower than modern methods falls short of what’s required for email threat detection. We could keep experimenting and fine-tuning the algorithm. But we’ve already achieved what we set out to do in this experiment. Given how difficult the model is to implement and the fact that it can’t be used in production, there’s little point in optimizing it further.

## Conclusion

It’s easy to see why the fruit fly connectome got so much attention: it’s not every day that you get to run a computational model of a fly’s brain to play DOOM instead of chasing the fly around the kitchen with a dishcloth. But the results aren’t ready for production yet – specialized tasks still call for purpose-built methods. To protect against email-borne vishing lures, we recommend an effective email security solution like [Kaspersky Security for Mail Server](https://www.kaspersky.com/enterprise-security/mail-server-security?icid=gl_sl_mail-server-security-in-post-link_sm-team_446c0e03edc3031b) – instead of a fruit fly brain.
