---
title: Tilgængelighedsintervaller
permalink: /da-DK/calendar-availability.html
related_al_page: 50104, Calendar Availability List (ListPart)
updated: 01. jan. 2027
---

# Tilgængelighedsintervaller

Tilgængelighedsintervaller konfigureres i delen **Availability Intervals** på Calendar Setup. Tilføj en række for hver ugedag og hvert tidsrum, der skal vises i kalenderen.

## Intervalfelter

- **Description** identificerer intervallet.
- **Day Of Week** vælger ugedagen.
- **All Day** markerer et heldagsinterval. Ellers skal du angive **Start Time** og **End Time**.
- **Valid From** er obligatorisk. **Valid Until** er valgfrit.
- **Recurrence Interval** gentager intervallet for ugedagen hver angivet uge.
- **Available** styrer, om intervallet vises som tilgængeligt eller utilgængeligt.

Slutdatoen må ikke ligge før startdatoen. For et tidsbestemt interval skal sluttidspunktet ligge efter starttidspunktet. Intervaller hen over midnat understøttes ikke.

Kalenderen viser tilgængelighed sammen med opgaver. Når du gemmer en opgave, kontrolleres den i forhold til de konfigurerede intervaller. Se [Kalenderopsætning](index.html?src=calendar-setup.md&view=article) for indstillingerne på den overordnede kalender.
