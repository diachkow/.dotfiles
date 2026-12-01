---
name: spec
description: Write an implementation plan (spec) to a file before touching code. Use when the user asks to prepare or revise a plan or spec, or to turn an earlier discussion into a reviewable document before coding.
---

# Spec: Plan Before Code

A spec turns a discussion into an agreed change. Its value is catching misunderstandings while they cost a paragraph instead of a diff. Specs are throwaway: they live in the worktree until the change ships, so precision beats staleness.

These are the user's preferences. For shaping the design itself see the `module-design` skill.

## What the user values

**Your understanding, not a paraphrase.** Open with a short restatement of why we're changing this and what changes, in your own words: the motivation, the scope including what deliberately stays untouched, and the constraints and inferences nobody spelled out. That's where a misread gets caught.

```
BAD:  We need to add invoice voiding.
GOOD: Finance can't reverse a sent invoice without deleting it, which breaks the audit trail.
      We add a Sent → Voided transition; voided invoices stay readable and emit InvoiceVoided.
      Refunds for paid invoices stay out of scope (separate flow, per discussion).
```

**Code-shaped contracts, prose for the why.** Types, function and method signatures, protocols, and schema changes say what changes more precisely than paragraphs do; prose explains why a decision went this way. Use the project's language, real symbol names, and real file paths. Snippets are contracts with `...` bodies: a finished function body turns review into line edits and hides the design. Pseudocode is welcome where the logic's shape is itself the decision: a state transition, a tricky query, a retry policy.

```python
# BAD: an implementation; the decision hides in the body
def void_invoice(invoice_id: InvoiceId, reason: VoidReason) -> Invoice:
    invoice = invoices.get(invoice_id)
    if invoice.status is not Status.SENT:
        raise InvoiceNotVoidable(invoice_id)
    ...  # 30 more lines

# GOOD: the contract; the decision sits in the types and failures
def void_invoice(invoice_id: InvoiceId, reason: VoidReason) -> Invoice: ...
# raises InvoiceNotFound; InvoiceNotVoidable unless the invoice is Sent
```

**Call stacks where the flow matters.** When a change threads through several modules, an indented tree from entrypoint to side effects, with a file per frame and new or changed frames marked, makes it easy to review. Show current against proposed when existing behavior changes.

```
POST /invoices/{id}/void            api/invoices.py
  void_invoice()                    billing/operations.py   ← new
    Invoice.void(at, reason)        billing/domain.py       ← new transition, refuses unless Sent
    invoices.save()
    events.publish(InvoiceVoided)                           ← new event
  InvoiceNotVoidable → 409
```

**Primitives first, shown through their clients.** For features that add behavior other parts of the system could plausibly need; skip it otherwise. Before designing feature code, look for existing primitives it can build on, and extend one rather than add a near-duplicate, because two near-duplicates make every future feature choose between them. Shape what's missing as primitives: small, general building blocks the feature composes, so the next feature starts from them instead of copying this one. Name the next client you expect. If none is plausible, say so and keep the code feature-local, so the user weighs the reuse instead of inheriting indirection silently.

Show each primitive through its clients first: a few lines of application-layer code that consumes and composes it, for this feature and for the next one. A client is any caller inside the codebase (another module, a service, a job, a handler), not only an HTTP one. Client snippets may have bodies, because the composition is what's under review: call sites show whether a shape holds up far better than signatures do.

When the shape is a real choice, offer two or three candidates, each shown the same way: clients, then the primitive, then a one-line tradeoff. Candidates should differ in how clients use them, not in naming. Recommend one. Then stop at a checkpoint: write only the candidates into the spec file and ask the user to pick, because every later section is built on that shape. After the pick, write the rest of the spec around it and cut the losers to a line each on why they lost.

```python
# Shape A (recommended): transitions as data, each aggregate declares its table
# client, this feature: billing/domain.py
INVOICE_LIFECYCLE = Lifecycle({Status.DRAFT: {Status.SENT}, Status.SENT: {Status.PAID, Status.VOIDED}})

class Invoice:
    def void(self, at: datetime, reason: VoidReason) -> "Invoice":
        status = INVOICE_LIFECYCLE.move(self.status, Status.VOIDED)  # IllegalTransition → InvoiceNotVoidable
        return replace(self, status=status, voided_at=at, void_reason=reason)

# client, next feature: quotes/domain.py
QUOTE_LIFECYCLE = Lifecycle({QuoteStatus.SENT: {QuoteStatus.ACCEPTED, QuoteStatus.EXPIRED}})

# primitive: core/lifecycle.py ← new
class Lifecycle(Generic[S]):
    def __init__(self, transitions: Mapping[S, set[S]]) -> None: ...
    def move(self, current: S, to: S) -> S: ...  # raises IllegalTransition
    def allowed(self, current: S) -> set[S]: ...  # e.g. which actions the UI offers

# Shape B: a guard per transition, no shared table
# client, this feature: billing/domain.py
class Invoice:
    @transition(from_=Status.SENT, to=Status.VOIDED)
    def void(self, at: datetime, reason: VoidReason) -> "Invoice": ...

# primitive: core/lifecycle.py ← new
def transition(*, from_: S | set[S], to: S) -> Callable[[F], F]: ...  # raises IllegalTransition

# Tradeoff: B reads locally at each method, but nothing can answer "what can happen next?",
# so every UI or job that needs it re-derives the rules. A keeps them in one table.
```

**Steps someone can execute.** An ordered implementation plan where each step is concrete enough to start on: which symbol in which file, and how you'd know it works (see `test-quality` for which tests are worth it). Steps that leave the code in a working state are easier to review and to resume; a preparatory refactor first and vertical slices after usually order them well. When the change touches persisted data, public contracts, or deploy order, the steps say how those move: migration, backfill, compatibility window.

```
BAD:  3. Update the service and API to support voiding.
GOOD: 3. Add `Invoice.void(at, reason) -> Invoice` in billing/domain.py;
         a paid invoice is refused with InvoiceNotVoidable.
         Done when domain tests cover Sent → Voided and Paid → refused.
```

**Decisions over options.** Recommend a design. Outside the shape checkpoint above, mention alternatives only when there were real contenders, briefly, with why they lost. Name tradeoffs you're accepting so they don't read as oversights later.

## Level of detail

Shape each spec to the change: a one-file fix can be a few paragraphs and a handful of steps. Include what a reviewer could disagree with and what an implementer (often you, next turn) needs at the point of change: paths, signatures, existing contracts the change has to respect. Leave the rest out.

## Questions and unknowns

Find facts yourself: how the code works, which callers exist, what a library does. Ask the user only about intent that would change the design: scope, user-visible behavior, priorities between competing goals. If the answer would reshape the whole spec, or there's too little to go on, interview the user first (see `grilling`) rather than inventing requirements. Otherwise write a provisional spec with explicit assumptions; it often helps the user decide faster.

Open questions left in the spec read best with a recommendation attached, so the user's reply settles them.

```
BAD:  - Not sure how to handle already-exported invoices.
GOOD: - Refuse voiding invoices already exported to the ledger?
        Recommended: yes; ledger corrections stay manual.
```

## Working with the file

- Write the spec to a file. Follow the repo's convention for plans if there is one; otherwise a `.md` file at the worktree root is fine. HTML (the `html` skill) is fine when it explains the design better, such as diagrams.
- Wait for the user's go before editing code. The user reads the file, so the reply only needs the path and whatever needs their attention.
- Iterate on the same file; one current document is easier to review than appended revisions.
