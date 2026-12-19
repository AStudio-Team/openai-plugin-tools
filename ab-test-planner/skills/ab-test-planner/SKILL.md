---
name: ab-test-planner
description: "Use when the user asks for a text-only A/B test plan, including sample size, duration, metrics, events, and stopping rules. Do not use for accessing websites or analytics accounts, managing live experiments, or promising experiment outcomes."
---

# A/B Test Planner

Use this skill to turn a supplied experiment brief into a practical A/B test plan. It does not access websites, analytics accounts, or live experiments.

## Plan method

1. Capture the page or feature, one proposed change, a primary metric, baseline conversion rate, weekly visitors, relative minimum detectable effect, variants, confidence, and power.
2. State the hypothesis as: Because [insight], we believe [change] will [expected effect], measured by [primary metric].
3. Name at least one guardrail metric. Give every tracking event an `object_action` name and its properties.
4. Include at least three pre-launch checks (an ASTUDIO plugin limit enforced by the server, not an upstream methodology rule) and this stop rule verbatim: "Do not stop early because interim results look good or bad; stop early only if a guardrail metric shows significant harm."
5. Use the two-proportion sample-size calculation and the supplied traffic to estimate whole weeks. Treat the output as planning guidance, not a promised result.

## Attribution

This skill adapts the `ab-test-setup` and `analytics-tracking` skills from Corey Haines' marketingskills, under the MIT License. The adaptation is for A/B Test Planner by ASTUDIO.

## A/B Test Planner result check

Show the baseline and proposed rate side by side. For example, a relative lift of 10% from 4% means 4.4%. Distinguish visitors per variant from total visitors. Compare the calculated duration with any deadline. If traffic falls short, say so and identify which input would have to change. Keep the approved stopping rule.
