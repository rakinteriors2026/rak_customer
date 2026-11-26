#!/usr/bin/env python3
"""Generate a minimalist PDF of the full RAK Interiors Customer API.

Reads nothing at runtime; the contract is encoded below and mirrors
docs/customer_API.md plus the services/showcase content features.

Output: docs/RAK_Customer_API_Reference.pdf
"""

from __future__ import annotations

import os
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib.colors import HexColor
from reportlab.lib.enums import TA_LEFT
from reportlab.platypus import (
    BaseDocTemplate,
    PageTemplate,
    Frame,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
    KeepTogether,
    FrameBreak,
    PageBreak,
    Flowable,
)
from reportlab.lib.styles import ParagraphStyle

# ---------------------------------------------------------------------------
# Palette — restrained, editorial, "interiors" warm neutral.
# ---------------------------------------------------------------------------
INK = HexColor("#1A1A1A")        # near-black body
MUTE = HexColor("#6E6E6E")       # secondary text
FAINT = HexColor("#9A9A9A")      # captions
RULE = HexColor("#E3E0DA")       # hairline rules
CODE_BG = HexColor("#F6F5F2")    # code block background
CODE_INK = HexColor("#30302C")   # code text
ACCENT = HexColor("#8A6D3B")     # muted brass accent
CHIP_BG = HexColor("#EFECE6")

METHOD_COLORS = {
    "GET": HexColor("#3C6E47"),
    "POST": HexColor("#8A6D3B"),
    "PUT": HexColor("#6A5C8A"),
    "PATCH": HexColor("#6A5C8A"),
    "DELETE": HexColor("#9A4A3A"),
}

FONT = "Helvetica"
FONT_B = "Helvetica-Bold"
MONO = "Courier"
MONO_B = "Courier-Bold"

PAGE_W, PAGE_H = A4
MARGIN = 20 * mm

# ---------------------------------------------------------------------------
# Styles
# ---------------------------------------------------------------------------
styles = {
    "cover_title": ParagraphStyle(
        "cover_title", fontName=FONT_B, fontSize=30, leading=34, textColor=INK
    ),
    "cover_sub": ParagraphStyle(
        "cover_sub", fontName=FONT, fontSize=12.5, leading=18, textColor=MUTE
    ),
    "cover_meta": ParagraphStyle(
        "cover_meta", fontName=FONT, fontSize=9.5, leading=15, textColor=FAINT
    ),
    "section": ParagraphStyle(
        "section", fontName=FONT_B, fontSize=16, leading=20, textColor=INK,
        spaceBefore=2, spaceAfter=2,
    ),
    "section_note": ParagraphStyle(
        "section_note", fontName=FONT, fontSize=9.5, leading=14, textColor=MUTE,
        spaceAfter=2,
    ),
    "path": ParagraphStyle(
        "path", fontName=MONO_B, fontSize=11, leading=14, textColor=INK,
    ),
    "meta_label": ParagraphStyle(
        "meta_label", fontName=FONT_B, fontSize=7.5, leading=11, textColor=FAINT,
    ),
    "meta_val": ParagraphStyle(
        "meta_val", fontName=FONT, fontSize=8.5, leading=12, textColor=INK,
    ),
    "desc": ParagraphStyle(
        "desc", fontName=FONT, fontSize=9, leading=13, textColor=MUTE,
        spaceBefore=2, spaceAfter=2,
    ),
    "block_label": ParagraphStyle(
        "block_label", fontName=FONT_B, fontSize=7.5, leading=11,
        textColor=ACCENT, spaceBefore=3, spaceAfter=1,
    ),
    "code": ParagraphStyle(
        "code", fontName=MONO, fontSize=8, leading=11.5, textColor=CODE_INK,
    ),
    "toc_h": ParagraphStyle(
        "toc_h", fontName=FONT_B, fontSize=13, leading=18, textColor=INK,
    ),
    "toc_row": ParagraphStyle(
        "toc_row", fontName=FONT, fontSize=10, leading=17, textColor=INK,
    ),
    "body": ParagraphStyle(
        "body", fontName=FONT, fontSize=9.5, leading=14, textColor=INK,
    ),
}


def esc(text: str) -> str:
    return (
        text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    )


# ---------------------------------------------------------------------------
# Custom flowables
# ---------------------------------------------------------------------------
class HRule(Flowable):
    def __init__(self, width, color=RULE, thickness=0.6, space=4):
        super().__init__()
        self.width = width
        self.color = color
        self.thickness = thickness
        self.space = space
        self.height = space

    def draw(self):
        self.canv.setStrokeColor(self.color)
        self.canv.setLineWidth(self.thickness)
        self.canv.line(0, self.space / 2, self.width, self.space / 2)


class MethodChip(Flowable):
    """A method chip + monospaced path on one line."""

    def __init__(self, method, path, width):
        super().__init__()
        self.method = method
        self.path = path
        self.width = width
        self.height = 15

    def draw(self):
        c = self.canv
        color = METHOD_COLORS.get(self.method, INK)
        chip_w = 15 + c.stringWidth(self.method, MONO_B, 8)
        chip_h = 12
        y = 1
        c.setFillColor(color)
        c.roundRect(0, y, chip_w, chip_h, 2.2, stroke=0, fill=1)
        c.setFillColor(HexColor("#FFFFFF"))
        c.setFont(MONO_B, 8)
        c.drawString(7.5, y + 3.4, self.method)
        c.setFillColor(INK)
        c.setFont(MONO_B, 10.5)
        c.drawString(chip_w + 8, y + 3.0, self.path)


def code_block(text: str, avail_w: float):
    """A shaded, padded code block flowable."""
    safe = esc(text)
    safe = safe.replace(" ", "&nbsp;").replace("\n", "<br/>")
    p = Paragraph(safe, styles["code"])
    tbl = Table([[p]], colWidths=[avail_w])
    tbl.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, -1), CODE_BG),
                ("LEFTPADDING", (0, 0), (-1, -1), 8),
                ("RIGHTPADDING", (0, 0), (-1, -1), 8),
                ("TOPPADDING", (0, 0), (-1, -1), 6),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
                ("LINEBELOW", (0, 0), (-1, -1), 2, CODE_BG),
            ]
        )
    )
    return tbl


# ---------------------------------------------------------------------------
# API content
# ---------------------------------------------------------------------------
# Each endpoint: method, path, auth, use_case, screen, desc, request, response
SECTIONS = [
    {
        "title": "Conventions",
        "note": "Base URL (prod) https://api.rakinteriors.in/v1 · (staging) "
                "https://staging-api.rakinteriors.in/v1. JSON over HTTPS only. "
                "Fields camelCase. Money = integer minor units (paise) + ISO 4217 "
                "currency. Timestamps ISO-8601 UTC. Pagination via opaque ?cursor= "
                "with nextCursor in the body. Auth via Authorization: Bearer "
                "<accessToken>; the server resolves the account from the token — "
                "accountId is never trusted from the client. Idempotency-Key "
                "recommended on POST /cart/items and POST /orders.",
        "errors": True,
        "endpoints": [],
    },
    {
        "title": "Auth & Session",
        "note": "Phone OTP sign-in for project clients and shop-only buyers. "
                "Demo code is 123456; production sends SMS and never returns the code.",
        "endpoints": [
            {
                "method": "POST", "path": "/auth/otp", "auth": "Public",
                "use": "RequestOtp", "screen": "Login — phone entry (/login)",
                "desc": "Request a login or delete-account OTP. Never reveals "
                        "whether the phone exists; always returns a challenge for "
                        "login. 429 if resendAfter has not passed.",
                "req": '{\n  "phone": "+919876540001",\n  "purpose": "login"\n}',
                "res": '200 OtpChallenge\n{\n  "id": "8f3c…",\n'
                       '  "phone": "+919876540001",\n'
                       '  "expiresAt": "2026-09-22T00:14:00.000Z",\n'
                       '  "resendAfter": "2026-09-22T00:09:30.000Z"\n}',
            },
            {
                "method": "POST", "path": "/auth/otp/verify", "auth": "Public",
                "use": "VerifyOtp", "screen": "Login — OTP entry (/login)",
                "desc": "Consume a login challenge. Creates the account if the "
                        "phone is new (displayName \"Guest buyer\", hasProjects "
                        "false) and issues tokens.",
                "req": '{\n  "challengeId": "8f3c…",\n  "code": "123456"\n}',
                "res": '200 Session\n{\n  "account": {\n    "id": "acc_projects",\n'
                       '    "phone": "+919876540001",\n'
                       '    "displayName": "Anjali Menon",\n'
                       '    "hasProjects": true\n  },\n'
                       '  "accessToken": "…",\n  "refreshToken": "…"\n}',
            },
            {
                "method": "POST", "path": "/auth/refresh", "auth": "Refresh token",
                "use": "(future adapter)", "screen": "Background token refresh",
                "desc": "Exchange a refresh token for a new session; rotate the "
                        "refresh token. Access tokens expire after 12 hours.",
                "req": '{\n  "refreshToken": "…"\n}',
                "res": '200 Session  (new access + rotated refresh)\n'
                       '401 invalid refresh',
            },
            {
                "method": "POST", "path": "/auth/logout", "auth": "Bearer",
                "use": "Logout", "screen": "Account — sign out",
                "desc": "Revoke all sessions for the account.",
                "req": "(empty body)",
                "res": "204 No Content",
            },
            {
                "method": "POST", "path": "/auth/account/delete", "auth": "Bearer",
                "use": "DeleteAccount", "screen": "Account — delete account "
                "(/account/delete)",
                "desc": "Consume a delete_account OTP for the same phone as the "
                        "signed-in account, then remove it. Code must be 6 digits.",
                "req": '{\n  "challengeId": "8f3c…",\n  "code": "123456",\n'
                       '  "phone": "+919876540001"\n}',
                "res": "204 No Content\n400 OTP mismatch / not 6 digits\n"
                       "401 not signed in",
            },
            {
                "method": "GET", "path": "/me", "auth": "Bearer",
                "use": "GetCurrentSession", "screen": "App startup / session "
                "restore · Account",
                "desc": "Hydrate the current account from the token.",
                "req": "(none)",
                "res": '200 Account\n{\n  "id": "acc_projects",\n'
                       '  "phone": "+919876540001",\n'
                       '  "displayName": "Anjali Menon",\n'
                       '  "hasProjects": true\n}',
            },
        ],
    },
    {
        "title": "Catalogue",
        "note": "Public shop browse — no token required.",
        "endpoints": [
            {
                "method": "GET", "path": "/categories", "auth": "Public",
                "use": "GetCategories", "screen": "Shop tab (/shop)",
                "desc": "Product categories ordered by sortIndex.",
                "req": "(none)",
                "res": '200\n{\n  "items": [\n'
                       '    { "id": "cat_furniture", "name": "Furniture" },\n'
                       '    { "id": "cat_lighting", "name": "Lighting" },\n'
                       '    { "id": "cat_storage", "name": "Storage" },\n'
                       '    { "id": "cat_decor", "name": "Decor" }\n  ]\n}',
            },
            {
                "method": "GET", "path": "/products", "auth": "Public",
                "use": "GetProducts", "screen": "Shop · Catalogue list",
                "desc": "Published products. Query: categoryId (filter), cursor, "
                        "limit (default 50). Ordered by sortCursor ascending.",
                "req": "?categoryId=cat_furniture&cursor=&limit=50",
                "res": '200 Page<CatalogueProduct>\n{\n  "items": [{\n'
                       '    "id": "prod_oak_table",\n'
                       '    "categoryId": "cat_furniture",\n'
                       '    "name": "Oak dining table",\n'
                       '    "description": "Solid European oak…",\n'
                       '    "salesMode": "fixed_price",\n'
                       '    "priceMinor": 1850000,\n'
                       '    "currency": "INR",\n'
                       '    "specs": "W 220cm · D 100cm · H 76cm",\n'
                       '    "imageHint": "table"\n  }],\n'
                       '  "nextCursor": "p5"\n}',
            },
            {
                "method": "GET", "path": "/products/{productId}", "auth": "Public",
                "use": "GetProduct", "screen": "Product detail "
                "(/shop/products/:id)",
                "desc": "A single published product. salesMode: fixed_price / "
                        "made_to_order (add to cart) or quotation_only (enquiry "
                        "only; priceMinor may be null).",
                "req": "(none)",
                "res": '200 CatalogueProduct\n'
                       '404 "This product is not available."',
            },
            {
                "method": "POST", "path": "/enquiries", "auth": "Optional",
                "use": "SubmitProductEnquiry", "screen": "Request a Quote "
                "(/enquiry)",
                "desc": "Record a bespoke / quotation-only enquiry. Optional auth "
                        "attaches accountId; productId optional but must be "
                        "published if set.",
                "req": '{\n  "message": "Need this sofa in 3.2m…",\n'
                       '  "productId": "prod_linen_sofa"\n}',
                "res": '201\n{\n  "id": "enq_…",\n  "message": "Need this sofa…",\n'
                       '  "createdAt": "2026-09-22T00:10:00.000Z",\n'
                       '  "accountId": "acc_projects",\n'
                       '  "productId": "prod_linen_sofa"\n}\n'
                       '400 "Tell us about the piece and your space."',
            },
        ],
    },
    {
        "title": "Services (reference content)",
        "note": "Public marketing content describing the interior services RAK "
                "offers and the engagement flow. Drives the Home service cards "
                "and the Services screens.",
        "endpoints": [
            {
                "method": "GET", "path": "/services", "auth": "Public",
                "use": "GetServices", "screen": "Home cards · Services list "
                "(/services)",
                "desc": "All interior services. The Home storefront uses the "
                        "lightweight subset (id, name, tagline, heroAsset).",
                "req": "(none)",
                "res": '200\n{\n  "items": [{\n'
                       '    "id": "svc_kitchens",\n'
                       '    "name": "Modular kitchens",\n'
                       '    "tagline": "Cook, store and gather",\n'
                       '    "heroAsset": "kitchen",\n'
                       '    "summary": "…", "description": "…",\n'
                       '    "durationLabel": "4–6 weeks",\n'
                       '    "startingPriceLabel": "From ₹1.5L",\n'
                       '    "highlights": ["…"],\n'
                       '    "steps": [\n'
                       '      { "title": "Consultation", "detail": "…" }\n'
                       '    ]\n  }]\n}',
            },
            {
                "method": "GET", "path": "/services/{serviceId}", "auth": "Public",
                "use": "GetService", "screen": "Service detail "
                "(/services/:id)",
                "desc": "One service with its highlights and numbered engagement "
                        "journey.",
                "req": "(none)",
                "res": '200 InteriorService\n'
                       '404 service not found',
            },
        ],
    },
    {
        "title": "Showcase (reference content)",
        "note": "Public gallery of completed RAK interiors used as reference work. "
                "Pieces may deep-link into the shop when productId is set.",
        "endpoints": [
            {
                "method": "GET", "path": "/showcase", "auth": "Public",
                "use": "GetShowcaseProjects", "screen": "Home gallery · Showcase "
                "list (/showcase)",
                "desc": "Completed projects. Home uses the lightweight subset "
                        "(id, title, styleLabel, locationLabel, coverAsset).",
                "req": "(none)",
                "res": '200\n{\n  "items": [{\n'
                       '    "id": "sho_kumarakom",\n'
                       '    "title": "Lakeside villa",\n'
                       '    "styleLabel": "Warm contemporary",\n'
                       '    "locationLabel": "Kumarakom, Kerala",\n'
                       '    "homeType": "4 BHK villa",\n'
                       '    "summary": "…", "story": "…",\n'
                       '    "scopeLabel": "Living, kitchen, bedrooms",\n'
                       '    "coverAsset": "living",\n'
                       '    "gallery": [\n'
                       '      { "asset": "living", "caption": "…" }\n'
                       '    ],\n'
                       '    "pieces": [\n'
                       '      { "name": "Oak table", "categoryLabel": "Furniture",\n'
                       '        "imageAsset": "table",\n'
                       '        "productId": "prod_oak_table", "note": null }\n'
                       '    ]\n  }]\n}',
            },
            {
                "method": "GET", "path": "/showcase/{projectId}", "auth": "Public",
                "use": "GetShowcaseProject", "screen": "Showcase detail "
                "(/showcase/:id)",
                "desc": "One completed project with gallery and pieces used.",
                "req": "(none)",
                "res": '200 ShowcaseProject\n404 project not found',
            },
        ],
    },
    {
        "title": "Shop branches",
        "note": "Branch list and per-product stock. Selection is device-local "
                "today; endpoints let a remote adapter replace it.",
        "endpoints": [
            {
                "method": "GET", "path": "/branches", "auth": "Public",
                "use": "ListShopBranches", "screen": "Shop — branch selector",
                "desc": "Showrooms. Default selected branch is Kochi.",
                "req": "(none)",
                "res": '200\n{\n  "items": [\n'
                       '    { "id": "kochi", "name": "Kochi",\n'
                       '      "area": "Vyttila, Kerala" },\n'
                       '    { "id": "bangalore", "name": "Bangalore",\n'
                       '      "area": "HSR Layout, Karnataka" }\n  ]\n}',
            },
            {
                "method": "GET",
                "path": "/branches/{branchId}/availability/{productId}",
                "auth": "Public", "use": "IsProductAvailableAtBranch",
                "screen": "Product detail · add-to-cart guard",
                "desc": "Whether a product is stocked at a branch. Demo: oak table "
                        "and linen sofa are unavailable in Bangalore.",
                "req": "(none)",
                "res": '200\n{ "available": true }\n'
                       '404 "That branch is not available."',
            },
        ],
    },
    {
        "title": "Cart",
        "note": "Server-authoritative cart. Guest cart has no Authorization; a "
                "signed-in account has one cart (cart_{accountId}). version "
                "increments on every mutation. totalMinor excludes delivery.",
        "endpoints": [
            {
                "method": "GET", "path": "/cart", "auth": "Optional",
                "use": "GetCart", "screen": "Cart tab (/cart)",
                "desc": "Current cart with lines and server-computed total.",
                "req": "(none)",
                "res": '200 ShoppingCart\n{\n  "id": "cart_acc_projects",\n'
                       '  "version": 4,\n  "totalMinor": 2770000,\n'
                       '  "currency": "INR",\n  "lines": [{\n'
                       '    "id": "line-uuid",\n'
                       '    "productId": "prod_oak_table",\n'
                       '    "name": "Oak dining table",\n'
                       '    "unitPriceMinor": 1850000,\n'
                       '    "currency": "INR", "quantity": 1,\n'
                       '    "unavailable": false, "repriced": false,\n'
                       '    "imageHint": "table"\n  }]\n}',
            },
            {
                "method": "POST", "path": "/cart/items", "auth": "Optional",
                "use": "AddCartItem", "screen": "Product detail — add to cart",
                "desc": "Add quantity 1 or increment the existing line. Rejects "
                        "quotation_only / priced-null items.",
                "req": '{\n  "productId": "prod_oak_table"\n}',
                "res": '200 full ShoppingCart\n404 product missing\n'
                       '400 "This item is available by quote only."',
            },
            {
                "method": "PATCH", "path": "/cart/lines/{lineId}", "auth": "Optional",
                "use": "UpdateCartLineQuantity", "screen": "Cart — quantity stepper",
                "desc": "Set a line quantity; quantity <= 0 deletes the line.",
                "req": '{\n  "quantity": 2\n}',
                "res": '200 full ShoppingCart\n'
                       '404 "This cart item is no longer available."',
            },
        ],
    },
    {
        "title": "Checkout & Orders",
        "note": "Auth required. Delivery charge ₹500.00 (50000 paise) is added "
                "only when placing the order; cart totals stay delivery-exclusive.",
        "endpoints": [
            {
                "method": "GET", "path": "/delivery-address", "auth": "Bearer",
                "use": "GetDeliveryAddress", "screen": "Checkout · Address "
                "(/address)",
                "desc": "The account's saved delivery address, if any.",
                "req": "(none)",
                "res": '200 DeliveryAddress\n{\n  "fullName": "Anjali Menon",\n'
                       '  "mobile": "+919876540001",\n'
                       '  "line": "12 Palm Avenue, Panampilly Nagar",\n'
                       '  "postcode": "682036"\n}\n204 if none saved',
            },
            {
                "method": "PUT", "path": "/delivery-address", "auth": "Bearer",
                "use": "SaveDeliveryAddress", "screen": "Address (/address)",
                "desc": "Upsert the single address per account. All fields "
                        "required.",
                "req": '{\n  "fullName": "Anjali Menon",\n'
                       '  "mobile": "+919876540001",\n'
                       '  "line": "12 Palm Avenue, Panampilly Nagar",\n'
                       '  "postcode": "682036"\n}',
                "res": '200 saved address\n'
                       '400 "Fill in every delivery field."\n401 not signed in',
            },
            {
                "method": "POST", "path": "/orders", "auth": "Bearer",
                "use": "PlaceOrder", "screen": "Checkout pay → confirmed "
                "(/checkout/pay)",
                "desc": "Place the current cart. Snapshots address + line "
                        "names/prices. Order total = cart total + 50000. Cart is "
                        "emptied afterwards. Idempotency-Key recommended.",
                "req": "(empty body; uses current cart + saved address)",
                "res": '201 ShopOrder\n{\n  "id": "ord_…",\n'
                       '  "accountId": "acc_projects",\n'
                       '  "status": "confirmed",\n'
                       '  "address": { … },\n  "lines": [{\n'
                       '    "id": "…", "productId": "prod_oak_table",\n'
                       '    "name": "Oak dining table", "imageHint": "table",\n'
                       '    "unitPriceMinor": 1850000, "currency": "INR",\n'
                       '    "quantity": 1\n  }],\n'
                       '  "totalMinor": 2820000, "currency": "INR",\n'
                       '  "createdAt": "2026-09-22T00:12:00.000Z"\n}\n'
                       '400 empty cart / no address / line unavailable',
            },
            {
                "method": "GET", "path": "/orders", "auth": "Bearer",
                "use": "ListShopOrders", "screen": "Orders tab (/orders)",
                "desc": "The account's orders, newest first.",
                "req": "(none)",
                "res": '200\n{ "items": [ ShopOrder, … ] }',
            },
            {
                "method": "GET", "path": "/orders/{orderId}", "auth": "Bearer",
                "use": "GetShopOrder", "screen": "Order tracking (/orders/:id)",
                "desc": "One order; must belong to the caller. status flows: "
                        "confirmed → preparing → dispatched → delivered (plus "
                        "cancellation / return states).",
                "req": "(none)",
                "res": '200 ShopOrder\n404 "This order is not available."',
            },
        ],
    },
    {
        "title": "Projects",
        "note": "Auth + ownership. Every project-scoped call verifies "
                "projects.accountId == token.accountId. Buyer-only accounts get an "
                "empty list, not an error.",
        "endpoints": [
            {
                "method": "GET", "path": "/projects", "auth": "Bearer",
                "use": "GetMyProjects", "screen": "Projects overview / list "
                "(/projects)",
                "desc": "The account's projects, cursor-paginated by sortCursor.",
                "req": "?cursor=",
                "res": '200 Page<InteriorProject>',
            },
            {
                "method": "GET", "path": "/projects/{projectId}", "auth": "Bearer",
                "use": "GetProject", "screen": "Project detail",
                "desc": "One project. progressPercent may be null (app hides the "
                        "bar); handover dates nullable. Includes milestones "
                        "(state completed | planned, stable sortIndex).",
                "req": "(none)",
                "res": '200 InteriorProject\n{\n  "id": "prj_albarari",\n'
                       '  "name": "Panampilly Nagar villa",\n'
                       '  "siteLabel": "Panampilly Nagar, Kochi",\n'
                       '  "phaseCode": "FITOUT",\n'
                       '  "phaseLabel": "Interior fit-out",\n'
                       '  "progressPercent": 62,\n'
                       '  "targetHandoverAt": "2026-12-15T00:00:00.000Z",\n'
                       '  "forecastHandoverAt": "2027-01-20T00:00:00.000Z",\n'
                       '  "updatedAt": "2026-09-08T03:30:00.000Z",\n'
                       '  "milestones": [{\n'
                       '    "id": "ms_ab_1", "title": "Design freeze",\n'
                       '    "state": "completed", "sortIndex": 0,\n'
                       '    "plannedAt": "2026-03-10T00:00:00.000Z",\n'
                       '    "completedAt": "2026-03-08T00:00:00.000Z",\n'
                       '    "note": "Approved drawings issued to site." }]\n}\n'
                       '404 "This project is not available."',
            },
            {
                "method": "GET", "path": "/projects/{projectId}/updates",
                "auth": "Bearer", "use": "GetProjectUpdates",
                "screen": "Site updates (/projects/:id/updates)",
                "desc": "Published site updates only, descending sortCursor, limit "
                        "default 20. Drafts never appear; withdrawn assets may be "
                        "listed but access 404s.",
                "req": "?cursor=&limit=20",
                "res": '200 Page<SiteUpdate>\n{\n  "items": [{\n'
                       '    "id": "upd_joinery",\n'
                       '    "projectId": "prj_albarari",\n'
                       '    "published": true,\n'
                       '    "note": "Joinery package delivered…",\n'
                       '    "eventAt": "2026-09-06T14:10:00.000Z",\n'
                       '    "sortCursor": "009",\n'
                       '    "assets": [\n'
                       '      { "assetId": "ast_joinery_1", "sortIndex": 0 }\n'
                       '    ]\n  }]\n}',
            },
            {
                "method": "GET", "path": "/projects/{projectId}/finance",
                "auth": "Bearer", "use": "GetProjectFinance",
                "screen": "Payments (/projects/:id/payments)",
                "desc": "Server-calculated ledger. App never sums lines; it shows "
                        "server totals. Finance is treated as stale when asOf is "
                        "older than 24h. 204 when no ledger yet.",
                "req": "(none)",
                "res": '200 ProjectFinance\n{\n  "projectId": "prj_albarari",\n'
                       '  "currency": "INR",\n'
                       '  "asOf": "2026-09-06T08:00:00.000Z",\n'
                       '  "totalContract": { "minorUnits": 185000000,\n'
                       '    "currency": "INR" },\n'
                       '  "approvedVariations": { … },\n'
                       '  "netReceived": { … },\n'
                       '  "outstandingTotal": { … },\n'
                       '  "amountCurrentlyDue": { … },\n'
                       '  "creditOverpayment": { … },\n'
                       '  "entries": [{\n'
                       '    "id": "led_retainer",\n'
                       '    "description": "Design retainer",\n'
                       '    "state": "posted",\n'
                       '    "amount": { "minorUnits": 15000000,\n'
                       '      "currency": "INR" },\n'
                       '    "postedAt": "2026-02-10T00:00:00.000Z" }],\n'
                       '  "dueSchedule": [{\n'
                       '    "id": "due_joinery", "label": "Stage 3 — joinery",\n'
                       '    "amount": { … },\n'
                       '    "dueAt": "2026-10-01T00:00:00.000Z" }]\n}\n'
                       '204 no ledger · 404 not owned',
            },
            {
                "method": "GET", "path": "/projects/{projectId}/documents",
                "auth": "Bearer", "use": "GetProjectDocuments",
                "screen": "Documents (/projects/:id/documents)",
                "desc": "Published documents, ordered by createdAt ascending. "
                        "type: agreement | quotation | invoice.",
                "req": "(none)",
                "res": '200\n{ "items": [{\n'
                       '  "id": "doc_agreement",\n'
                       '  "projectId": "prj_albarari",\n'
                       '  "type": "agreement",\n'
                       '  "title": "Interior works agreement",\n'
                       '  "assetId": "ast_doc_agreement",\n'
                       '  "createdAt": "2026-03-09T00:00:00.000Z" }] }',
            },
            {
                "method": "GET", "path": "/projects/{projectId}/designs",
                "auth": "Bearer", "use": "GetApprovedDesigns",
                "screen": "Designs (/projects/:id/designs)",
                "desc": "Only approved AND published designs, ordered by sortIndex. "
                        "Read-only gallery — no approve/reject here.",
                "req": "(none)",
                "res": '200\n{ "items": [{\n'
                       '  "id": "dsn_living",\n'
                       '  "projectId": "prj_albarari",\n'
                       '  "title": "Living room",\n'
                       '  "versionLabel": "Rev C",\n'
                       '  "assetIds": ["ast_design_living"] }] }',
            },
        ],
    },
    {
        "title": "Asset access (signed URLs)",
        "note": "Photos, PDFs and design images are never raw URLs on list "
                "endpoints. The client requests a short-lived URL (TTL 2 minutes) "
                "immediately before display and re-requests on expiry. Unpublished "
                "or withdrawn assets 404.",
        "endpoints": [
            {
                "method": "POST", "path": "/assets/{assetId}/access",
                "auth": "Bearer",
                "use": "RequestAssetAccess / document / design access",
                "screen": "Photo, document & design viewers",
                "desc": "Single shared endpoint. Acceptable aliases: "
                        "/updates/assets/{id}/access, /documents/assets/{id}/access, "
                        "/designs/assets/{id}/access.",
                "req": "(none)",
                "res": '200 AssetAccess\n{\n  "assetId": "ast_joinery_1",\n'
                       '  "signedUrl": "https://cdn.example/…?sig=…",\n'
                       '  "expiresAt": "2026-09-22T00:12:00.000Z",\n'
                       '  "visualHint": "joinery",\n'
                       '  "caption": "Wardrobe carcasses on site"\n}\n'
                       '404 missing / unpublished / withdrawn',
            },
        ],
    },
    {
        "title": "Support",
        "note": "Auth. Owned tickets only; a foreign ticket id returns not-found. "
                "Exactly one of projectId or orderId is set per ticket.",
        "endpoints": [
            {
                "method": "GET", "path": "/support/queries", "auth": "Bearer",
                "use": "GetSupportQueries", "screen": "Support list (/support)",
                "desc": "The account's tickets, newest first.",
                "req": "(none)",
                "res": '200\n{ "items": [{\n'
                       '  "id": "qry_ab_joinery",\n'
                       '  "accountId": "acc_projects",\n'
                       '  "projectId": "prj_albarari", "orderId": null,\n'
                       '  "subject": "Joinery delivery window",\n'
                       '  "message": "Please confirm the install week.",\n'
                       '  "status": "open",\n'
                       '  "queueLabel": "Project coordination",\n'
                       '  "createdAt": "2026-09-05T10:00:00.000Z" }] }',
            },
            {
                "method": "GET", "path": "/support/queries/{queryId}",
                "auth": "Bearer", "use": "GetSupportQuery",
                "screen": "Ticket detail (/support/:id)",
                "desc": "One owned ticket.",
                "req": "(none)",
                "res": '200 SupportQuery\n404 "This ticket is not available."',
            },
            {
                "method": "GET", "path": "/support/contexts", "auth": "Bearer",
                "use": "GetSupportContexts", "screen": "New query (/support/new)",
                "desc": "Options the create-ticket form can attach. kind: project "
                        "| order.",
                "req": "(none)",
                "res": '200\n{ "options": [\n'
                       '  { "kind": "project", "id": "prj_albarari",\n'
                       '    "label": "Panampilly Nagar villa" },\n'
                       '  { "kind": "order", "id": "ord_…",\n'
                       '    "label": "Order ord_…" }\n] }',
            },
            {
                "method": "POST", "path": "/support/queries", "auth": "Bearer",
                "use": "CreateSupportQuery", "screen": "New query (/support/new)",
                "desc": "Create a ticket against a project or an order (never both "
                        "or neither).",
                "req": '{\n  "subject": "Joinery delivery window",\n'
                       '  "message": "Please confirm the install week.",\n'
                       '  "projectId": "prj_albarari"\n}',
                "res": '201 SupportQuery (status "open",\n'
                       '  queueLabel "Customer support")\n'
                       '400 "Choose a project or an order, not both."\n'
                       '404 project/order not owned',
            },
        ],
    },
    {
        "title": "Notifications & Devices",
        "note": "Auth. In-app inbox is the recovery surface; push is a bonus. "
                "Device registration happens after login and is removed on logout.",
        "endpoints": [
            {
                "method": "GET", "path": "/notifications", "auth": "Bearer",
                "use": "GetNotifications", "screen": "Notifications "
                "(/notifications)",
                "desc": "In-app messages, newest first. targetType: none | project "
                        "| document.",
                "req": "(none)",
                "res": '200\n{ "items": [{\n'
                       '  "id": "ntf_update",\n'
                       '  "title": "New site photos",\n'
                       '  "body": "Joinery photos have been published.",\n'
                       '  "targetType": "project",\n'
                       '  "targetId": "prj_albarari",\n'
                       '  "read": false,\n'
                       '  "createdAt": "2026-09-06T14:15:00.000Z" }] }',
            },
            {
                "method": "POST", "path": "/notifications/{id}/read",
                "auth": "Bearer", "use": "MarkNotificationRead",
                "screen": "Notifications — tap item",
                "desc": "Mark a notification read.",
                "req": "(none)",
                "res": '200 notification with read: true\n'
                       '404 "This notification is not available."',
            },
            {
                "method": "POST", "path": "/notifications/{id}/recheck",
                "auth": "Bearer", "use": "RecheckNotificationAccess",
                "screen": "Deep-link handler (before navigating)",
                "desc": "Re-verify the user may still open the target before "
                        "navigating. Denied targets route to /access-denied.",
                "req": "(none)",
                "res": '200\n{ "destination": "project",\n'
                       '  "projectId": "prj_albarari" }\n'
                       '// or { "destination": "none" }\n'
                       '// or { "destination": "denied" }',
            },
            {
                "method": "POST", "path": "/devices", "auth": "Bearer",
                "use": "RegisterDevice", "screen": "After login",
                "desc": "Upsert the device by (accountId, installationId). If push "
                        "is denied, pushToken is stored as null.",
                "req": '{\n  "platform": "ios",\n'
                       '  "installationId": "install-uuid",\n'
                       '  "pushToken": "fcm-or-apns",\n'
                       '  "pushPermissionGranted": true\n}',
                "res": '200\n{\n  "id": "dev_acc_projects_install-uuid",\n'
                       '  "accountId": "acc_projects",\n'
                       '  "platform": "ios",\n'
                       '  "installationId": "install-uuid",\n'
                       '  "pushToken": "fcm-or-apns"\n}',
            },
            {
                "method": "DELETE", "path": "/devices/{installationId}",
                "auth": "Bearer", "use": "UnregisterDevice", "screen": "On logout",
                "desc": "Remove the device row for this account.",
                "req": "(none)",
                "res": "204 No Content",
            },
        ],
    },
]

ERROR_ROWS = [
    ("400", "validation", "ValidationFailure", "Bad phone/OTP, empty cart, quote-only add"),
    ("401", "unauthorized", "UnauthorizedFailure", "Missing/expired token, checkout w/o session"),
    ("404", "not_found", "NotFoundFailure", "Product, project, order, ticket, asset withdrawn"),
    ("409", "conflict", "ConflictFailure", "Cart version mismatch (optimistic locking)"),
    ("429", "rate_limited", "RateLimitedFailure", "OTP resend before resendAfter"),
    ("500", "unknown", "UnknownFailure", "Unhandled server error"),
]


# ---------------------------------------------------------------------------
# Document assembly
# ---------------------------------------------------------------------------
CONTENT_W = PAGE_W - 2 * MARGIN


def on_page(canvas, doc):
    """Footer: running title + page number, hairline above."""
    canvas.saveState()
    page = canvas.getPageNumber()
    if page > 1:
        canvas.setStrokeColor(RULE)
        canvas.setLineWidth(0.5)
        canvas.line(MARGIN, 14 * mm, PAGE_W - MARGIN, 14 * mm)
        canvas.setFont(FONT, 7.5)
        canvas.setFillColor(FAINT)
        canvas.drawString(MARGIN, 10 * mm, "RAK Interiors · Customer API Reference")
        canvas.drawRightString(PAGE_W - MARGIN, 10 * mm, str(page))
    canvas.restoreState()


def meta_table(ep):
    """Auth / Use case / Used on grid."""
    rows = [
        [Paragraph("AUTH", styles["meta_label"]),
         Paragraph(esc(ep["auth"]), styles["meta_val"])],
        [Paragraph("USE CASE", styles["meta_label"]),
         Paragraph(esc(ep["use"]), styles["meta_val"])],
        [Paragraph("USED ON", styles["meta_label"]),
         Paragraph(esc(ep["screen"]), styles["meta_val"])],
    ]
    t = Table(rows, colWidths=[22 * mm, CONTENT_W - 22 * mm])
    t.setStyle(
        TableStyle(
            [
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("LEFTPADDING", (0, 0), (-1, -1), 0),
                ("RIGHTPADDING", (0, 0), (-1, -1), 0),
                ("TOPPADDING", (0, 0), (-1, -1), 1.5),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 1.5),
            ]
        )
    )
    return t


def build():
    out_path = os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "docs",
        "RAK_Customer_API_Reference.pdf",
    )

    doc = BaseDocTemplate(
        out_path,
        pagesize=A4,
        leftMargin=MARGIN,
        rightMargin=MARGIN,
        topMargin=MARGIN,
        bottomMargin=20 * mm,
        title="RAK Interiors — Customer API Reference",
        author="RAK Interiors",
    )
    frame = Frame(
        MARGIN, 18 * mm, CONTENT_W, PAGE_H - MARGIN - 18 * mm, id="main"
    )
    doc.addPageTemplates([PageTemplate(id="all", frames=[frame], onPage=on_page)])

    story = []

    # ---- Cover ----
    story.append(Spacer(1, 55 * mm))
    story.append(Paragraph("Customer API", styles["cover_title"]))
    story.append(Paragraph("Reference", styles["cover_title"]))
    story.append(Spacer(1, 6 * mm))
    story.append(HRule(68 * mm, color=ACCENT, thickness=1.2, space=8))
    story.append(Spacer(1, 4 * mm))
    story.append(
        Paragraph(
            "The complete HTTP contract behind every function and screen of the "
            "RAK Interiors customer app — request bodies, response bodies, and "
            "where each endpoint is used.",
            styles["cover_sub"],
        )
    )
    story.append(Spacer(1, 10 * mm))
    story.append(
        Paragraph(
            "Version 1.0.0 &nbsp;·&nbsp; rak_customer (Flutter)<br/>"
            "Source of truth: lib/features and lib/core/domain<br/>"
            "Base URL &nbsp;https://api.rakinteriors.in/v1",
            styles["cover_meta"],
        )
    )
    story.append(PageBreak())

    # ---- Contents ----
    story.append(Paragraph("Contents", styles["toc_h"]))
    story.append(HRule(CONTENT_W, space=8))
    story.append(Spacer(1, 2 * mm))
    for i, sec in enumerate(SECTIONS, 1):
        count = len(sec["endpoints"])
        tail = f"{count} endpoint{'s' if count != 1 else ''}" if count else "overview"
        row = Table(
            [[
                Paragraph(f"{i:02d}&nbsp;&nbsp;{esc(sec['title'])}", styles["toc_row"]),
                Paragraph(tail, ParagraphStyle(
                    "toc_tail", parent=styles["toc_row"], textColor=FAINT,
                    alignment=2)),
            ]],
            colWidths=[CONTENT_W - 40 * mm, 40 * mm],
        )
        row.setStyle(TableStyle([
            ("LEFTPADDING", (0, 0), (-1, -1), 0),
            ("RIGHTPADDING", (0, 0), (-1, -1), 0),
            ("TOPPADDING", (0, 0), (-1, -1), 0),
            ("BOTTOMPADDING", (0, 0), (-1, -1), 0),
        ]))
        story.append(row)
    story.append(PageBreak())

    # ---- Sections ----
    for i, sec in enumerate(SECTIONS, 1):
        head = [
            Paragraph(f"{i:02d}  {esc(sec['title'])}", styles["section"]),
            HRule(CONTENT_W, space=7),
        ]
        if sec.get("note"):
            head.append(Paragraph(esc(sec["note"]), styles["section_note"]))
        story.append(KeepTogether(head))
        story.append(Spacer(1, 3 * mm))

        if sec.get("errors"):
            story.append(Paragraph("Error envelope", styles["block_label"]))
            story.append(code_block(
                '{\n  "error": {\n    "code": "validation",\n'
                '    "message": "Enter a phone number with country code…"\n  }\n}',
                CONTENT_W))
            story.append(Spacer(1, 3 * mm))
            story.append(Paragraph("Status codes", styles["block_label"]))
            erows = [[
                Paragraph("<b>HTTP</b>", styles["meta_val"]),
                Paragraph("<b>code</b>", styles["meta_val"]),
                Paragraph("<b>App Failure</b>", styles["meta_val"]),
                Paragraph("<b>Typical cause</b>", styles["meta_val"]),
            ]]
            for r in ERROR_ROWS:
                erows.append([Paragraph(esc(c), styles["meta_val"]) for c in r])
            et = Table(erows, colWidths=[14 * mm, 26 * mm, 40 * mm,
                                         CONTENT_W - 80 * mm])
            et.setStyle(TableStyle([
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("LEFTPADDING", (0, 0), (-1, -1), 4),
                ("RIGHTPADDING", (0, 0), (-1, -1), 4),
                ("TOPPADDING", (0, 0), (-1, -1), 4),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
                ("LINEBELOW", (0, 0), (-1, 0), 0.6, RULE),
                ("LINEBELOW", (0, 1), (-1, -2), 0.3, RULE),
                ("BACKGROUND", (0, 0), (-1, 0), CHIP_BG),
            ]))
            story.append(et)
            story.append(Spacer(1, 6 * mm))

        for ep in sec["endpoints"]:
            block = [
                MethodChip(ep["method"], ep["path"], CONTENT_W),
                Spacer(1, 2),
                meta_table(ep),
            ]
            if ep.get("desc"):
                block.append(Paragraph(esc(ep["desc"]), styles["desc"]))
            block.append(Paragraph("REQUEST", styles["block_label"]))
            block.append(code_block(ep["req"], CONTENT_W))
            block.append(Paragraph("RESPONSE", styles["block_label"]))
            block.append(code_block(ep["res"], CONTENT_W))
            block.append(Spacer(1, 7 * mm))
            story.append(KeepTogether(block))

    doc.build(story)
    return out_path


if __name__ == "__main__":
    path = build()
    print("Wrote", path)
