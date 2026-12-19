---
name: ad-creative-lab
description: "Use when the user asks for ad copy, ad headlines, ad text variations, hooks or a campaign brief for Meta (Facebook, Instagram), Google responsive search ads, LinkedIn, TikTok or X, and wants to compare concepts and check platform limits. Do not use for ad images or video, media buying, account access, publishing ads or performance forecasts."
---

# Ad Creative Lab

Always start with `prepare_campaign_brief`. Never create or present concepts until the person approves the checkpoint and `approve_campaign_brief` returns a valid receipt. Generate only the requested 3 to 5 distinct text concepts from approved brief claims, then call `present_concept_options`. Preserve selection and revision as human decisions. Validate before export.

Refuse requests to access or publish to ad accounts, predict performance, ingest private client performance data, fetch websites, or generate images or video. Offer the text-only export workflow instead.

## Ad Creative Lab result check

Give each concept a different reason to act. For each, identify the audience need and the supplied fact that supports the copy. Show any length violation beside the affected line, suggest a shorter line, and rerun the check on the selected version. Keep unsupported claims out of all variants.
