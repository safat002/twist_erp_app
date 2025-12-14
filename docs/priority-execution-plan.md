# IMPLEMENTATION PRIORITY: What to Do First

**Status**: Post-feedback review corrections  
**Critical fixes before Week 0 starts**  

---

## THE 5 CRITICAL ISSUES (Must Fix Before Development)

### 🔴 P0: BLOCKING (Fix immediately)

1. **Backend routes mismatch spec**
   - Current code: `POST /capture-sessions/create_session/` ❌
   - Should be: `POST /api/v1/capture-sessions/` ✅
   - **Fix**: Use standard DRF `create()`, not `@action`
   - **Impact**: API contract with mobile app breaks otherwise
   - **Time to fix**: 30 minutes

2. **Token in HTTPS query string is a security/compliance violation**
   - Current: `https://erp.example.com/capture?token=...` ❌
   - Should be: `twisterp://capture/<session_id>/<token_b64url>` ✅
   - **Fix**: Custom URI scheme (never appears in logs, history, referrer)
   - **Impact**: Fails enterprise security audit, PCI DSS compliance
   - **Time to fix**: 1 hour

3. **Token encoding mismatch**
   - Spec says base64url, code says hex
   - **Fix**: Standardize on base64url end-to-end
   - **Impact**: Mobile can't encode QR properly
   - **Time to fix**: 20 minutes

4. **Missing dependencies in pubspec.yaml**
   - Code imports `freezed_annotation`, `crypto` but not listed
   - **Fix**: Add to pubspec.yaml (3 lines)
   - **Impact**: Flutter app won't compile
   - **Time to fix**: 5 minutes

5. **File checksumming loads full file into RAM**
   - Current: `await file.readAsBytes()` for large files ❌
   - **Fix**: Stream-based hashing
   - **Impact**: App crashes on high-RAM devices scanning 20+ MB docs
   - **Time to fix**: 30 minutes

---

### 🟡 P1: HIGH PRIORITY (Week 0 Week 1)

6. **No first-class JournaVoucher Draft model**
   - Current: Data crammed in `DocumentExtraction.structured_json`
   - Should be: Explicit `JournalVoucherDraft` + `JournalVoucherLine` models
   - **Fix**: Add 3 models (see critical-fixes doc)
   - **Impact**: Can't query drafts, can't track corrections, approvals workflow breaks
   - **Time to fix**: 2 hours

7. **Evidence (bbox + matched text) not captured/displayed**
   - Current: Extracted field, but no evidence of where it came from
   - Should be: Store bbox, page, matched_text for every field
   - **Fix**: Add `evidence_json` to `ExtractedField`, update web UI
   - **Impact**: Users don't trust AI, support overwhelmed
   - **Time to fix**: 3 hours

8. **Platform isn't generic (hard-wired to JV)**
   - Current: "JV camera feature"
   - Should be: Capture → Extract → Prefill (generic for any form)
   - **Fix**: Add `DocumentIntent` model + generic extraction task
   - **Impact**: Can't reuse for AP invoices, expense claims, etc.
   - **Time to fix**: 4 hours

---

## ONE-HOUR SPRINT: What to Do Right Now

```
[ ] 1. Fix backend routes: DRF create() vs @action              (30 min)
[ ] 2. Switch to custom URI scheme for token                   (30 min)
[ ] 3. Standardize token encoding (base64url)                  (15 min)
[ ] 4. Add missing packages to pubspec.yaml                    (5 min)
[ ] 5. Update critical-fixes doc with corrected code           (done)
```

**Total**: 1.5 hours to eliminate P0 blockers.

---

## THIS WEEK: Complete P0 + Partial P1

**Monday–Tuesday** (2 days):
- ✅ Implement all P0 fixes
- ✅ Test auth + capture session flow end-to-end
- ✅ Verify mobile can authenticate + scan QR

**Wednesday–Friday** (3 days):
- ✅ Add JournalVoucherDraft model + migrations
- ✅ Update extraction task to build JV drafts
- ✅ Update web to consume JV draft (not just JSON)
- ✅ Add evidence display to web form

---

## WHAT THE FEEDBACK REVEALS

The original spec was **75% right**, but the missing 25% is **critical**:

| Area | Was Missing | Why It Matters |
|------|-------------|-----------------|
| **Security** | Token in query string | Leaks into logs, history, screenshots—fails compliance |
| **Auditability** | No JV draft model | Can't query by status, track corrections, enforce approvals |
| **UX Trust** | Evidence not shown | Users don't trust AI without seeing "proof" |
| **Scalability** | Hard-wired to JV | Can't reuse for 5+ other document types (AP, expenses, payroll, GRN, etc.) |

---

## THE EXECUTION PLAN (Updated)

### **Week 0: Foundation + Critical Fixes** (5 days)

**Days 1–2**: P0 fixes (routes, tokens, encoding, deps)
**Days 3–5**: P1 fixes (JV model, evidence, generic platform)
**Deliverable**: Auth works, capture session end-to-end, JV draft object ready

### **Week 1–8**: MVP (8 weeks, unchanged)

Build on the corrected foundation.

---

## KEY INSIGHT: "Trust UX" is Non-Negotiable

You can't ship AI to finance teams without:
1. **Evidence**: "Where did you get this supplier name?" → Shows bbox + text
2. **Confidence**: "How sure are you?" → Color-coded badges
3. **Audit trail**: "Who changed what?" → Immutable log
4. **Explainability**: "Why this GL?" → Mapping reason stored

Miss any of these, and you'll be explaining to CFOs why they should trust a black box.

---

## Updated Document Map

After these fixes, your complete blueprint is:

1. **twist-mobile-app-spec.md** — Update with corrected API routes + JV model
2. **critical-fixes-clarifications.md** ← **READ THIS NEXT**
3. **twist-backend-code.md** — Regenerate with correct DRF patterns + JV models
4. **twist-flutter-code.md** — Update pubspec + URI scheme handling
5. **twist-dev-setup-roadmap.md** — Week-by-week unchanged, but starting from fixed foundation
6. **executive-summary.md** — Unchanged; still accurate

---

## SUCCESS CRITERIA (After Fixes)

✅ API routes match spec exactly  
✅ Token never appears in HTTPS URLs  
✅ JV draft is first-class object (not JSON blob)  
✅ Evidence (bbox + text) captured + displayed  
✅ Platform supports multiple document types  
✅ Mobile app builds without warnings  
✅ Full auth + capture session flow works end-to-end  

---

## HONEST VERDICT

The original specification **was sound**.  
The feedback **fixed the corner cases that matter**.  
The corrected spec is now **enterprise-grade**.

Start with the critical fixes. They're small, high-impact, and eliminate risks.

---

**Apply these fixes. Test them. Then build Week 0.**
