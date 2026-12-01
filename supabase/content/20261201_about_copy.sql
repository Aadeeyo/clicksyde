-- Clicksyde: About page copy update (1 Dec 2026, Option 1 from the copy deck).
-- Swaps the old flip-card, timeline and rule wording for the new wording in the live site.
-- Only exact old sentences are replaced, so anything the team already changed in the admin
-- (for example the timeline years) stays as it is. One update, so it starts one rebuild. Safe to run twice.
-- Run in Supabase > SQL Editor.
update site_content set data = replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(data::text,
    $cs$What makes you say no to a client?$cs$,
    $cs$When do you say no to a client?$cs$),
    $cs$Jollof. Which jollof is an ongoing office debate we refuse to settle publicly.$cs$,
    $cs$Jollof. Obviously. Is there even any need to ask?$cs$),
    $cs$This orange. We had it matched off a sunset. Okay, off a screen. Still counts.$cs$,
    $cs$Orange. Look around, it's kind of our whole thing.$cs$),
    $cs$Because every brand wants to be on the side people click. That's the whole job.$cs$,
    $cs$A brand is either on the side people click or the side they scroll past. We move you from one to the other.$cs$),
    $cs$Kerning, captions, and whether a meme is still funny after 48 hours.$cs$,
    $cs$Who the idea belonged to. It's always “your” idea until the client loves it, then it's “ours.”$cs$),
    $cs$silence when it's very close.$cs$,
    $cs$silence when it's veryyyyy close.$cs$),
    $cs$When we can't see how we'd make them money. We'd rather tell you than take your budget.$cs$,
    $cs$When the numbers don't add up. We'd rather lose the job than waste your naira.$cs$),
    $cs$Clicksyde started as a few young people who were tired of watching good brands market themselves badly.$cs$,
    $cs$A few of us were tired of watching good brands market themselves badly. So we started a group chat and argued about it.$cs$),
    $cs$The first client who took a chance$cs$,
    $cs$The client who took a chance on us$cs$),
    $cs$they told a friend, and the friend told two more.$cs$,
    $cs$they told a friend, and the friend brought two more.$cs$),
    $cs$From side project to studio$cs$,
    $cs$From side project to full agency$cs$),
    $cs$Making brands impossible to overlook$cs$,
    $cs$Marketing that clicks. Still the only kind we do.$cs$),
    $cs$Strategy, content, ads and experiences for businesses that want to grow, and a blog for everyone who wants to learn how.$cs$,
    $cs$PR, digital marketing and talent management for brands that want results, plus an Insights page for anyone curious how we think.$cs$),
    $cs$We're in your WhatsApp, not just your inbox.$cs$,
    $cs$We're in your WhatsApp, not buried in your inbox.$cs$),
    $cs$If something isn't working we'll say so$cs$,
    $cs$If something isn't working, we'll say so$cs$)::jsonb,
  updated_at = now()
where id = 'site';
