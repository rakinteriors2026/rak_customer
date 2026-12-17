#!/usr/bin/env python3
"""Generate the PDF spec of the RAK customer APIs that are still pending.

Every request/response shape below is derived from the Flutter code:
entities in lib/features/*/domain/entities, the JSON parsers in the
*_remote_repository_impl.dart files, and the screens that would call them.
It follows the live backend's convention (one PHP handler, endpoint chosen
by ?key=..., JSON bodies in camelCase).

Output: docs/RAK_Pending_API_Spec.pdf
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from generate_api_pdf import (  # noqa: E402  (shared look with the main reference)
    A4, ACCENT, CHIP_BG, CODE_BG, CONTENT_W, FAINT, FONT, HRule, INK,
    KeepTogether, MARGIN, MethodChip, PAGE_H, PAGE_W, PageBreak, Paragraph,
    ParagraphStyle, RULE, Spacer, Table, TableStyle, BaseDocTemplate, Frame,
    PageTemplate, code_block, esc, mm, styles,
)

BASE_URL = "https://dev.rakinteriors.in/mobile_app/customer_app_handler.php"

# ---------------------------------------------------------------------------
# Shared JSON fragments (exact field names the app parses today)
# ---------------------------------------------------------------------------
SHOP_ORDER = '''{
  "id": "ord_1726991400000",
  "accountId": "acc_buyer",
  "status": "cancellation_requested",
  "address": {
    "fullName": "Rahul Nair",
    "mobile": "+919876540002",
    "line": "12 MG Road, Ernakulam",
    "postcode": "682016"
  },
  "lines": [
    {
      "id": "line_1",
      "productId": "prod_oak_table",
      "name": "Oak dining table",
      "imageHint": "table",
      "unitPriceMinor": 1850000,
      "currency": "INR",
      "quantity": 1
    }
  ],
  "totalMinor": 1850000,
  "currency": "INR",
  "createdAt": "2026-09-22T00:10:00.000Z"
}'''

SUPPORT_QUERY_FIELDS = '''  "id": "qry_1726991400000",
  "accountId": "acc_projects",
  "projectId": "prj_albarari",
  "orderId": null,
  "subject": "Site access",
  "message": "Please confirm the next visit window.",
  "status": "replied",
  "queueLabel": "Project coordination",
  "createdAt": "2026-09-08T06:30:00.000Z"'''

ACCOUNT = '''{
  "id": "acc_projects",
  "phone": "+919876540001",
  "displayName": "Anjali Menon",
  "hasProjects": true,
  "userName": "anjali.menon",
  "email": "anjali@example.com",
  "admissionId": "ADM-2026-0142",
  "enquiryRefNo": "ENQ-2026-0088",
  "projectStatus": "in_progress"
}'''

# ---------------------------------------------------------------------------
# Content
# ---------------------------------------------------------------------------
SECTIONS = [
    {
        "title": "Conventions",
        "note": (
            "Same rules as the endpoints already live. One handler: "
            f"{BASE_URL}. The endpoint is chosen by the ?key= query parameter; "
            "for POST/PUT/PATCH the client also sends \"key\" inside the JSON "
            "body. Other parameters for GET go in the query string. "
            "Authenticated calls send Authorization: Bearer <accessToken>; the "
            "server resolves the account from the token and must never trust an "
            "accountId sent by the client. Fields are camelCase. Money is an "
            "integer in minor units (paise) plus an ISO 4217 currency. "
            "Timestamps are ISO-8601 UTC. Lists are returned as {\"items\": [...]}."
        ),
        "errors": True,
        "endpoints": [],
    },
    {
        "title": "Project approvals",
        "note": (
            "Quotation and design review. Today the decisions live only in "
            "memory (lib/features/projects/presentation/approval_book.dart) and "
            "start from hard-coded sample data, so nothing reaches RAK and "
            "everything is lost on restart. The rules below are the ones "
            "ApprovalBook.decide() enforces now; the server should own them."
        ),
        "endpoints": [
            {
                "method": "GET", "key": "project-approvals", "auth": "Bearer (project owner)",
                "use": "ApprovalBook.forProject / current / history / pendingCount",
                "screen": "Review quotation & design (/projects/:id/review/...), project home badge",
                "today": "In-memory list seeded with sample decisions",
                "desc": (
                    "Every published version of the project's quotation and design, "
                    "newest version last per kind. The latest version per kind is the "
                    "one the customer can act on; older ones form the history. "
                    "kind: quotation | design. status: pending | approved | rejected | "
                    "revised. decidedAt and comment are null while pending."
                ),
                "req": "GET ?key=project-approvals&projectId=prj_albarari",
                "res": '''200
{
  "items": [
    {
      "projectId": "prj_albarari",
      "kind": "quotation",
      "version": 3,
      "title": "Interior quotation",
      "status": "revised",
      "decidedAt": "2026-08-12T00:00:00.000Z",
      "comment": "Living and bedroom allowances were updated."
    },
    {
      "projectId": "prj_albarari",
      "kind": "quotation",
      "version": 4,
      "title": "Interior quotation",
      "status": "pending",
      "decidedAt": null,
      "comment": null
    },
    {
      "projectId": "prj_albarari",
      "kind": "design",
      "version": 3,
      "title": "Living room design",
      "status": "pending",
      "decidedAt": null,
      "comment": null
    }
  ]
}
404 "This project is not available."  (not owned by the caller)''',
            },
            {
                "method": "POST", "key": "submit-approval", "auth": "Bearer (project owner)",
                "use": "ApprovalBook.decide",
                "screen": "Approve / Reject quotation or design (/projects/:id/review/:kind/approve|reject)",
                "today": "Updates the in-memory list only",
                "desc": (
                    "Approve or reject the latest pending version. decision: "
                    "approved | rejected. comment is optional when approving and "
                    "required when rejecting. version must be the latest version for "
                    "that kind."
                ),
                "req": '''{
  "key": "submit-approval",
  "projectId": "prj_albarari",
  "kind": "quotation",
  "version": 4,
  "decision": "rejected",
  "comment": "Kitchen run was too wide for the site."
}''',
                "res": '''200  (the updated decision)
{
  "projectId": "prj_albarari",
  "kind": "quotation",
  "version": 4,
  "title": "Interior quotation",
  "status": "rejected",
  "decidedAt": "2026-09-22T00:10:00.000Z",
  "comment": "Kitchen run was too wide for the site."
}
400 "Add a reason before rejecting."
404 "Nothing has been published for review on this project."
409 "Version 3 is outdated. Review version 4 instead."
409 "Version 4 is already approved."''',
            },
        ],
    },
    {
        "title": "Payments",
        "note": (
            "The UPI / Card screen (PaymentProviderPage in checkout_pages.dart) "
            "calls place-order directly; there is no payment step. The screen "
            "already tells the customer \"The order is confirmed only after this "
            "payment is verified\", so the server should create the order only "
            "after the payment succeeds. The payable amount is the cart total; "
            "the server computes it, the client never sends a price."
        ),
        "endpoints": [
            {
                "method": "POST", "key": "create-payment", "auth": "Bearer",
                "use": "PlaceOrderCubit.submit (payment step before the order)",
                "screen": "Secure payment (/checkout/payment)",
                "today": "Not called; the app goes straight to place-order",
                "desc": (
                    "Start a payment for the current cart. method: upi | card "
                    "(the two options on the screen). idempotencyKey is a UUID the "
                    "app generates once per attempt so a retry never charges twice. "
                    "checkout carries whatever the payment provider's SDK needs to "
                    "open its sheet."
                ),
                "req": '''{
  "key": "create-payment",
  "method": "upi",
  "idempotencyKey": "5f0c2b7e-8f7a-4c1d-9b0a-2e6f1d3c4a55"
}''',
                "res": '''200
{
  "paymentId": "pay_01J8Z6...",
  "status": "pending",
  "method": "upi",
  "amountMinor": 1850000,
  "currency": "INR",
  "expiresAt": "2026-09-22T00:25:00.000Z",
  "checkout": {
    "provider": "<provider name>",
    "providerOrderId": "<provider order id>",
    "publicKey": "<provider publishable key>"
  }
}
400 "Your cart is empty."
400 "Add a delivery address first."
400 "Some items are no longer available."''',
            },
            {
                "method": "GET", "key": "payment-status", "auth": "Bearer",
                "use": "PlaceOrderCubit (poll after the provider sheet closes)",
                "screen": "Secure payment -> Payment successful / declined",
                "today": "Declined / successful states are simulated",
                "desc": (
                    "status: pending | succeeded | failed. On succeeded the server "
                    "has created the order (same shape as get-order-detail) and "
                    "emptied the cart. On failed the cart is unchanged, matching the "
                    "screen's message. While pending the app keeps showing \"Payment "
                    "pending. Closing this screen does not confirm the order.\""
                ),
                "req": "GET ?key=payment-status&paymentId=pay_01J8Z6...",
                "res": '''200  succeeded
{
  "paymentId": "pay_01J8Z6...",
  "status": "succeeded",
  "order": { ...ShopOrder, "status": "confirmed" }
}

200  failed
{
  "paymentId": "pay_01J8Z6...",
  "status": "failed",
  "failureMessage": "The payment was declined. Your cart is unchanged."
}''',
            },
        ],
    },
    {
        "title": "Order cancellation & returns",
        "note": (
            "CheckoutRemoteRepositoryImpl.updateStatus always returns \"Order "
            "status changes are handled by RAK support\", so these buttons fail "
            "against the API. The reason picked on the Cancellation & returns "
            "screen is never sent. The \"Move to review\", \"Approve and cancel\" "
            "and \"Simulate next status\" buttons are demo-only: those status "
            "changes belong to RAK staff and should be removed from the app. "
            "Status values (ShopOrder.knownStatuses): confirmed, preparing, "
            "dispatched, delivered, cancellation_requested, under_review, "
            "cancellation_rejected, cancelled, return_requested, refund_initiated, "
            "refund_completed. get-orders and get-order-detail must return them."
        ),
        "endpoints": [
            {
                "method": "POST", "key": "request-order-cancellation", "auth": "Bearer (order owner)",
                "use": "UpdateShopOrderStatus (status cancellation_requested)",
                "screen": "Cancellation & returns (/orders/:id/help) -> Submit cancellation request",
                "today": "Returns ServiceUnavailableFailure",
                "desc": (
                    "Allowed only while the order is confirmed or preparing "
                    "(ShopOrder.cancellableStatuses). reason is one of the four "
                    "options on the screen."
                ),
                "req": '''{
  "key": "request-order-cancellation",
  "orderId": "ord_1726991400000",
  "reason": "Ordered by mistake"
}

reason: "Ordered by mistake" | "Changed my mind" |
        "Found a better price" | "Delivery date too late"''',
                "res": "200  ShopOrder (status \"cancellation_requested\")\n"
                       + SHOP_ORDER
                       + "\n404 \"This order is not available.\""
                       + "\n409 \"This order can no longer be cancelled. Request a return instead.\"",
            },
            {
                "method": "POST", "key": "request-order-return", "auth": "Bearer (order owner)",
                "use": "UpdateShopOrderStatus (status return_requested)",
                "screen": "Cancellation & refund (/orders/:id/cancellation) -> Request a return",
                "today": "Returns ServiceUnavailableFailure",
                "desc": (
                    "Allowed only once the order is dispatched or delivered "
                    "(ShopOrder.returnableStatuses)."
                ),
                "req": '''{
  "key": "request-order-return",
  "orderId": "ord_1726991400000",
  "reason": "Changed my mind"
}''',
                "res": '''200  ShopOrder (status "return_requested", same shape as above)
404 "This order is not available."
409 "A return can be requested after dispatch."''',
            },
        ],
    },
    {
        "title": "Support tickets",
        "note": (
            "The consultant's reply on the ticket screen is a fixed sentence "
            "built in SupportQuery.consultantReply, and \"Close question\" calls "
            "updateStatus, which always fails against the API. Ticket status: "
            "open | replied | closed."
        ),
        "endpoints": [
            {
                "method": "GET", "key": "support-query-detail", "auth": "Bearer (ticket owner)",
                "use": "GetSupportQuery",
                "screen": "RAK Support ticket (/support/:id)",
                "today": "Live, but has no replies field; reply text is hard-coded",
                "desc": (
                    "Existing endpoint; add a replies array, oldest first. "
                    "author: consultant | customer."
                ),
                "req": "GET ?key=support-query-detail&queryId=qry_1726991400000",
                "res": "200\n{\n" + SUPPORT_QUERY_FIELDS + ''',
  "replies": [
    {
      "id": "rpl_1",
      "author": "consultant",
      "authorName": "Meera, RAK Support",
      "message": "I have your note and will confirm the visit window by tomorrow.",
      "createdAt": "2026-09-08T09:12:00.000Z"
    }
  ]
}''',
            },
            {
                "method": "POST", "key": "close-support-query", "auth": "Bearer (ticket owner)",
                "use": "UpdateSupportStatus (status closed)",
                "screen": "RAK Support ticket -> Close question",
                "today": "Returns ServiceUnavailableFailure",
                "desc": "The app shows Close question only when status is replied.",
                "req": '''{
  "key": "close-support-query",
  "queryId": "qry_1726991400000"
}''',
                "res": "200  SupportQuery\n{\n"
                       + SUPPORT_QUERY_FIELDS.replace('"replied"', '"closed"')
                       + "\n}\n404 \"This question is not available.\"\n"
                         "409 \"Only a replied question can be closed.\"",
            },
        ],
    },
    {
        "title": "Quote enquiries",
        "note": (
            "accept-enquiry and decline-enquiry are live. Any other status change "
            "(contacted, quote_prepared, quoted, closed) is written only to the "
            "local database by EnquiryRemoteRepositoryImpl.updateStatus, and every "
            "submitted enquiry is also copied locally. Those statuses are RAK "
            "staff actions: the server should set them and return them from the "
            "existing list/detail endpoints. No new customer endpoint is needed; "
            "below is the response contract the app parses."
        ),
        "endpoints": [
            {
                "method": "GET", "key": "enquiry-detail", "auth": "Bearer",
                "use": "GetProductEnquiry / ListProductEnquiries (enquiries)",
                "screen": "Quote enquiries (/account/enquiries), enquiry detail",
                "today": "Live; staff statuses never arrive, local copy used instead",
                "desc": (
                    "status: pending | submitted | contacted | quote_prepared | "
                    "quoted | accepted | declined | closed. Accept / Decline is shown "
                    "only when status is quoted, so quotedAmountMinor and quoteNotes "
                    "must be filled by then."
                ),
                "req": "GET ?key=enquiry-detail&enquiryId=enq_1726991400000",
                "res": '''200
{
  "id": "enq_1726991400000",
  "message": "Need this sofa in 3.2m with a chaise.",
  "createdAt": "2026-09-22T00:10:00.000Z",
  "accountId": "acc_projects",
  "productId": "prod_linen_sofa",
  "productName": "Linen sofa",
  "productImage": "https://cdn.rakinteriors.in/products/linen_sofa.jpg",
  "status": "quoted",
  "quotedAmountMinor": 21500000,
  "currency": "INR",
  "quoteNotes": "3.2m frame with right-hand chaise, 6-week lead time.",
  "customerNotes": null,
  "respondedAt": null
}''',
            },
        ],
    },
    {
        "title": "Push notifications",
        "note": (
            "register-device already sends the FCM token, but the app has no "
            "FirebaseMessaging.onMessage, onMessageOpenedApp or "
            "getInitialMessage handler, so pushes are never shown in the app or "
            "opened at the right screen. This is the FCM message the app should "
            "expect; data mirrors InAppNotification so a tap can reuse the "
            "existing notification-recheck flow before navigating."
        ),
        "endpoints": [
            {
                "method": "PUSH", "key": "FCM message (server -> device)", "auth": "FCM token from register-device",
                "use": "NotificationsCubit / RecheckNotificationAccess",
                "screen": "System notification -> Notifications (/notifications) or target",
                "today": "Token registered; messages not handled",
                "desc": (
                    "targetType: none | project | document. targetId is \"\" when "
                    "targetType is none. All data values are strings (FCM rule). The "
                    "same notification must also appear in the notifications list "
                    "with the same id."
                ),
                "req": "(sent by the server through FCM)",
                "res": '''{
  "token": "<pushToken from register-device>",
  "notification": {
    "title": "New site photos",
    "body": "Kitchen cabinets are installed. Tap to see the update."
  },
  "data": {
    "notificationId": "ntf_1726991400000",
    "targetType": "project",
    "targetId": "prj_albarari",
    "createdAt": "2026-09-22T00:10:00.000Z"
  }
}''',
            },
        ],
    },
    {
        "title": "Profile",
        "note": (
            "Account details (/account/details) only displays the profile from "
            "customer-profile. The Account entity already has these fields; "
            "phone stays read-only because it is the sign-in identity."
        ),
        "endpoints": [
            {
                "method": "POST", "key": "update-profile", "auth": "Bearer",
                "use": "(new) UpdateProfile",
                "screen": "Account details (/account/details)",
                "today": "Not available; page is read-only",
                "desc": "Send only the fields that changed.",
                "req": '''{
  "key": "update-profile",
  "displayName": "Anjali Menon",
  "email": "anjali@example.com"
}''',
                "res": "200  Account\n" + ACCOUNT
                       + "\n400 \"Enter a valid email address.\"",
            },
        ],
    },
    {
        "title": "Content still bundled in the app",
        "note": (
            "Materials & Finishes (sales_kit_pages.dart) and the handover hero "
            "image (project_handover_page.dart) use fixed text and bundled "
            "images under assets/photos. Product photos, 3D models and 360 frames "
            "already come from the API (imageUrls, modelGlbUrl, modelUsdzUrl, "
            "spinFrameUrls) and are not pending."
        ),
        "endpoints": [
            {
                "method": "GET", "key": "sales-kit", "auth": "Bearer",
                "use": "(new) GetSalesKit",
                "screen": "Materials & Finishes (/sales-kit), Project story (/sales-kit/story)",
                "today": "Hard-coded \"The Courtyard Home\" and one material",
                "desc": "specs are the label/value rows the screens show.",
                "req": "GET ?key=sales-kit",
                "res": '''200
{
  "featuredProject": {
    "id": "kit_courtyard_home",
    "title": "The Courtyard Home",
    "subtitle": "Design concept · Project story",
    "imageUrl": "https://cdn.rakinteriors.in/kit/courtyard_home.jpg",
    "specs": [
      { "label": "Scope", "value": "Living, kitchen and bedrooms" },
      { "label": "Style", "value": "Warm contemporary" }
    ],
    "approach": "Warm oak, soft light and storage built into every wall.",
    "materialIds": ["mat_oak_laminate"]
  },
  "materials": [
    {
      "id": "mat_oak_laminate",
      "name": "Oak-look laminate",
      "summary": "Woodgrain finish for wardrobes and TV units.",
      "imageUrl": "https://cdn.rakinteriors.in/kit/oak_laminate.jpg"
    }
  ]
}''',
            },
            {
                "method": "GET", "key": "material-detail", "auth": "Bearer",
                "use": "(new) GetMaterial",
                "screen": "Material guide (/sales-kit/materials)",
                "today": "Hard-coded \"Oak-look laminate\"",
                "desc": "\"Ask about this material\" opens a support question; no extra API.",
                "req": "GET ?key=material-detail&materialId=mat_oak_laminate",
                "res": '''200
{
  "id": "mat_oak_laminate",
  "name": "Oak-look laminate",
  "subtitle": "Material guide",
  "imageUrl": "https://cdn.rakinteriors.in/kit/oak_laminate.jpg",
  "specs": [
    { "label": "Used for", "value": "Wardrobes, TV units, kitchen shutters" },
    { "label": "Appearance", "value": "Woodgrain, matte" },
    { "label": "Selection", "value": "Confirmed with your designer" }
  ],
  "care": "Wipe with a soft damp cloth. Avoid abrasive cleaners."
}
404 "This material is not available."''',
            },
            {
                "method": "GET", "key": "project-detail", "auth": "Bearer (project owner)",
                "use": "GetProject",
                "screen": "Handover (/projects/:id/handover)",
                "today": "Live; hero image is assets/photos/living_room_design.png",
                "desc": "Existing endpoint; add one optional field. null keeps the bundled image.",
                "req": "GET ?key=project-detail&projectId=prj_albarari",
                "res": '''200  (existing InteriorProject fields, plus)
{
  ...,
  "handoverImageUrl": "https://cdn.rakinteriors.in/projects/prj_albarari/handover.jpg"
}''',
            },
        ],
    },
]

ERROR_ROWS = [
    ["400", "validation", "ValidationFailure", "Missing or invalid field; rule from the endpoint"],
    ["401", "unauthorized", "UnauthorizedFailure", "Missing or expired token (the app refreshes once, then signs out)"],
    ["404", "not_found", "NotFoundFailure", "Unknown id, or the item belongs to another account"],
    ["409", "conflict", "ConflictFailure", "Wrong state: outdated version, already decided, not cancellable"],
    ["429", "rate_limited", "RateLimitedFailure", "Too many requests"],
    ["5xx", "-", "ServiceUnavailableFailure", "Server error"],
]


def on_page(canvas, doc):
    canvas.saveState()
    page = canvas.getPageNumber()
    if page > 1:
        canvas.setStrokeColor(RULE)
        canvas.setLineWidth(0.5)
        canvas.line(MARGIN, 14 * mm, PAGE_W - MARGIN, 14 * mm)
        canvas.setFont(FONT, 7.5)
        canvas.setFillColor(FAINT)
        canvas.drawString(MARGIN, 10 * mm, "RAK Interiors · Pending Customer APIs")
        canvas.drawRightString(PAGE_W - MARGIN, 10 * mm, str(page))
    canvas.restoreState()


def meta_table(ep):
    rows = []
    for label, field in (("AUTH", "auth"), ("APP CODE", "use"),
                         ("USED ON", "screen"), ("TODAY", "today")):
        rows.append([Paragraph(label, styles["meta_label"]),
                     Paragraph(esc(ep[field]), styles["meta_val"])])
    t = Table(rows, colWidths=[22 * mm, CONTENT_W - 22 * mm])
    t.setStyle(TableStyle([
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 0),
        ("RIGHTPADDING", (0, 0), (-1, -1), 0),
        ("TOPPADDING", (0, 0), (-1, -1), 1.5),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 1.5),
    ]))
    return t


def plain_table(header, rows, widths):
    data = [[Paragraph(f"<b>{esc(h)}</b>", styles["meta_val"]) for h in header]]
    data += [[Paragraph(esc(c), styles["meta_val"]) for c in r] for r in rows]
    t = Table(data, colWidths=widths, repeatRows=1)
    t.setStyle(TableStyle([
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 4),
        ("RIGHTPADDING", (0, 0), (-1, -1), 4),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
        ("LINEBELOW", (0, 0), (-1, 0), 0.6, RULE),
        ("LINEBELOW", (0, 1), (-1, -2), 0.3, RULE),
        ("BACKGROUND", (0, 0), (-1, 0), CHIP_BG),
    ]))
    return t


def build():
    out_path = os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "docs", "RAK_Pending_API_Spec.pdf",
    )
    doc = BaseDocTemplate(
        out_path, pagesize=A4, leftMargin=MARGIN, rightMargin=MARGIN,
        topMargin=MARGIN, bottomMargin=20 * mm,
        title="RAK Interiors — Pending Customer APIs", author="RAK Interiors",
    )
    frame = Frame(MARGIN, 18 * mm, CONTENT_W, PAGE_H - MARGIN - 18 * mm, id="main")
    doc.addPageTemplates([PageTemplate(id="all", frames=[frame], onPage=on_page)])

    story = []
    endpoint_count = sum(len(s["endpoints"]) for s in SECTIONS)

    # Cover
    story.append(Spacer(1, 55 * mm))
    story.append(Paragraph("Pending", styles["cover_title"]))
    story.append(Paragraph("Customer APIs", styles["cover_title"]))
    story.append(Spacer(1, 6 * mm))
    story.append(HRule(68 * mm, color=ACCENT, thickness=1.2, space=8))
    story.append(Spacer(1, 4 * mm))
    story.append(Paragraph(
        "The endpoints the RAK Interiors customer app still needs from the "
        "backend, with request and response JSON taken from the app's own "
        "entities, parsers and screens.", styles["cover_sub"]))
    story.append(Spacer(1, 10 * mm))
    story.append(Paragraph(
        f"{endpoint_count} endpoints / contracts &nbsp;·&nbsp; rak_customer (Flutter)<br/>"
        "Source of truth: lib/features/*/domain/entities and *_remote_repository_impl.dart<br/>"
        f"Handler &nbsp;{esc(BASE_URL)}", styles["cover_meta"]))
    story.append(PageBreak())

    # Summary
    story.append(Paragraph("Summary", styles["toc_h"]))
    story.append(HRule(CONTENT_W, space=8))
    rows = []
    for i, sec in enumerate(SECTIONS, 1):
        if not sec["endpoints"]:
            continue
        for ep in sec["endpoints"]:
            rows.append([f"{i:02d} {sec['title']}", ep["key"], ep["today"]])
    story.append(plain_table(["Area", "Key", "Today in the app"], rows,
                             [42 * mm, 48 * mm, CONTENT_W - 90 * mm]))
    story.append(PageBreak())

    # Sections
    for i, sec in enumerate(SECTIONS, 1):
        head = [Paragraph(f"{i:02d}  {esc(sec['title'])}", styles["section"]),
                HRule(CONTENT_W, space=7)]
        if sec.get("note"):
            head.append(Paragraph(esc(sec["note"]), styles["section_note"]))
        head.append(Spacer(1, 3 * mm))
        if not sec["endpoints"]:
            story.append(KeepTogether(head))
            head = []

        if sec.get("errors"):
            story.append(Paragraph("REQUEST SHAPE", styles["block_label"]))
            story.append(code_block(
                f"POST {BASE_URL}?key=submit-approval\n"
                "Authorization: Bearer <accessToken>\n"
                "Content-Type: application/json\n\n"
                '{\n  "key": "submit-approval",\n  ...fields\n}', CONTENT_W))
            story.append(Spacer(1, 3 * mm))
            story.append(Paragraph("ERROR BODY (either form is accepted by the app)",
                                   styles["block_label"]))
            story.append(code_block(
                '{ "status": "error", "code": 409,\n'
                '  "message": "Version 3 is outdated. Review version 4 instead." }\n\n'
                '{ "error": { "code": "conflict",\n'
                '             "message": "Version 3 is outdated. Review version 4 instead." } }',
                CONTENT_W))
            story.append(Spacer(1, 3 * mm))
            story.append(Paragraph("STATUS CODES", styles["block_label"]))
            story.append(plain_table(["HTTP", "code", "App Failure", "When"], ERROR_ROWS,
                                     [14 * mm, 26 * mm, 42 * mm, CONTENT_W - 82 * mm]))
            story.append(Spacer(1, 6 * mm))

        for ep in sec["endpoints"]:
            block = [MethodChip(ep["method"], ep["key"], CONTENT_W),
                     Spacer(1, 2), meta_table(ep)]
            if ep.get("desc"):
                block.append(Paragraph(esc(ep["desc"]), styles["desc"]))
            block.append(Paragraph("REQUEST", styles["block_label"]))
            block.append(code_block(ep["req"], CONTENT_W))
            block.append(Paragraph("RESPONSE", styles["block_label"]))
            block.append(code_block(ep["res"], CONTENT_W))
            block.append(Spacer(1, 7 * mm))
            # Keep the section heading on the same page as its first endpoint.
            story.append(KeepTogether(head + block))
            head = []

    doc.build(story)
    return out_path


if __name__ == "__main__":
    print("Wrote", build())
