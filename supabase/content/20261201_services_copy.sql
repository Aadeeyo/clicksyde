-- Clicksyde: Services page copy update (1 Dec 2026, Option 1 from the copy deck).
-- Puts the new note wording, the new Talent Management note and the renamed filter chips
-- into the live site. Run once in Supabase > SQL Editor.
-- Note: this replaces the services and the problem finder saved by the admin. Run it before
-- anyone edits services in the admin, or their edits to the notes are overwritten.
update site_content
set data = jsonb_set(
      jsonb_set(coalesce(data, '{}'::jsonb), '{services}', $cs_json$[
 {
  "id": "strategy",
  "t": "Brand Strategy",
  "s": "Decide who you are before the market does it for you.",
  "c": "#DDE3F6",
  "rot": -2,
  "cat": "think",
  "body": "We work out what makes your brand different, who it's for and how it should sound. Then we write it down, so every campaign after this starts from the same place.",
  "get": [
   "Positioning and messaging framework",
   "Audience and competitor research",
   "Brand voice guide",
   "90-day marketing roadmap"
  ],
  "for": [
   "New brands",
   "Rebrands",
   "Businesses that feel invisible"
  ]
 },
 {
  "id": "social",
  "t": "Social Media Management",
  "s": "Your brand, online, every day, sounding like a person and not a press release.",
  "c": "#FFE600",
  "rot": 1.5,
  "cat": "show",
  "body": "We plan, create and run your social channels, so your brand shows up consistently and sounds like a person.",
  "get": [
   "Monthly content calendar",
   "Copy, design and scheduling",
   "Community management",
   "Monthly performance report"
  ],
  "for": [
   "Brands posting inconsistently",
   "Teams without an in-house social lead"
  ]
 },
 {
  "id": "content",
  "t": "Content Production",
  "s": "Photo and video that looks like money was spent wisely.",
  "c": "#DDF3E2",
  "rot": -1,
  "cat": "show",
  "body": "Shoots, short-form video, product photography and campaign films. We write it, shoot it, edit it and cut it for every platform it needs to live on.",
  "get": [
   "Creative concept and script",
   "Photo and video shoots",
   "Edits for Reels, TikTok and YouTube",
   "Asset library you own"
  ],
  "for": [
   "Product launches",
   "Campaigns",
   "Always-on content"
  ]
 },
 {
  "id": "ads",
  "t": "Performance Ads",
  "s": "Every naira of ad spend should be able to explain itself.",
  "c": "#D8BDF0",
  "rot": 2,
  "cat": "grow",
  "body": "We set up your ads, test what works, cut what doesn't and move the budget to match. Then we tell you exactly what happened.",
  "get": [
   "Campaign setup and tracking",
   "Ad creative and copy testing",
   "Weekly optimisation",
   "Clear cost-per-result reporting"
  ],
  "for": [
   "E-commerce",
   "Lead generation",
   "App installs"
  ]
 },
 {
  "id": "feedback",
  "t": "Customer Feedback Campaigns",
  "s": "Turn what customers say into your best marketing.",
  "c": "#E3EEF8",
  "rot": -1.5,
  "cat": "think",
  "body": "We collect, organise and act on what your customers are telling you, then turn the good stuff into stories and the hard stuff into fixes. It's how we helped Domino's Pizza tell a stronger product story.",
  "get": [
   "Feedback collection system",
   "Insight report",
   "Testimonial and UGC content",
   "Response playbook"
  ],
  "for": [
   "Restaurants and retail",
   "Service businesses",
   "Brands with reviews piling up"
  ]
 },
 {
  "id": "influencer",
  "t": "Influencer & Creator Marketing",
  "s": "The right voices, not just the loudest ones.",
  "c": "#FDE3EA",
  "rot": 1,
  "cat": "show",
  "body": "We find creators your audience already trusts, brief them properly, manage the paperwork and measure what each partnership actually brought in.",
  "get": [
   "Creator shortlist and vetting",
   "Briefs and contracts",
   "Campaign management",
   "Reach and conversion tracking"
  ],
  "for": [
   "Launches",
   "Awareness pushes",
   "Brands entering a new audience"
  ]
 },
 {
  "id": "activations",
  "t": "Experiential & Activations",
  "s": "Moments people film, share and talk about.",
  "c": "#11C5F0",
  "rot": -2.5,
  "cat": "show",
  "body": "Pop-ups, events, sampling and street activations designed to be experienced in person and amplified online.",
  "get": [
   "Concept and run-of-show",
   "Vendor and venue management",
   "On-site content capture",
   "Post-event recap"
  ],
  "for": [
   "Product launches",
   "Festivals and events",
   "Community building"
  ]
 },
 {
  "id": "pr",
  "t": "PR & Communications",
  "s": "Shape what's said about you when you're not in the room.",
  "c": "#DDF3E2",
  "rot": 2.5,
  "cat": "grow",
  "body": "We shape how your brand is talked about: press, partnerships and the statements that matter. When something big happens, good or bad, you already have people who know what to say.",
  "get": [
   "Media list and pitching",
   "Press releases",
   "Founder thought leadership",
   "Crisis comms plan"
  ],
  "for": [
   "Funding announcements",
   "Founders building a profile",
   "Brand milestones"
  ]
 },
 {
  "id": "web",
  "t": "Websites & Digital",
  "s": "A home online that works as hard as you do.",
  "c": "#2CB8AD",
  "rot": -1,
  "cat": "grow",
  "body": "Landing pages, websites and digital experiences built to convert visitors into leads, like the one you're reading right now.",
  "get": [
   "UX and copy",
   "Design and build",
   "Analytics and tracking",
   "Conversion optimisation"
  ],
  "for": [
   "Launches",
   "Lead generation",
   "Brands with an outdated site"
  ]
 },
 {
  "id": "talent",
  "t": "Talent Management",
  "s": "Turning great talent into paid partnerships.",
  "c": "#FFB38A",
  "rot": 1.5,
  "cat": "grow",
  "body": "We represent creators and talent, match them with the right brand partnerships, and handle the negotiations and delivery. Brands get talent that fits. Talent gets deals worth taking.",
  "get": [
   "Brand partnership matching",
   "Deal negotiation and contracts",
   "Campaign delivery and scheduling",
   "Media kit and rate card"
  ],
  "for": [
   "Creators and influencers",
   "Brands looking for the right talent",
   "Long-term ambassador deals"
  ]
 }
]$cs_json$::jsonb, true),
      '{problems}', $cs_json$[
 {
  "p": "Nobody knows we exist",
  "h": "Visibility",
  "ids": [
   "social",
   "influencer",
   "activations",
   "pr"
  ]
 },
 {
  "p": "People see us but don't buy",
  "h": "Sales",
  "ids": [
   "ads",
   "web",
   "strategy"
  ]
 },
 {
  "p": "Our brand feels generic",
  "h": "Brand",
  "ids": [
   "strategy",
   "content"
  ]
 },
 {
  "p": "Customers aren't coming back",
  "h": "Loyalty",
  "ids": [
   "feedback",
   "social"
  ]
 },
 {
  "p": "We're launching something new",
  "h": "Launches",
  "ids": [
   "strategy",
   "content",
   "influencer",
   "activations"
  ]
 },
 {
  "p": "Our content looks cheap",
  "h": "Content",
  "ids": [
   "content",
   "social"
  ]
 }
]$cs_json$::jsonb, true),
    updated_at = now()
where id = 'site';
