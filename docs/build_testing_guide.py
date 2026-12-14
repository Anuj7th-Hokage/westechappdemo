"""Build the Wastech testing and working guide as DOCX and PDF."""

from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor
from reportlab.lib import colors
from reportlab.lib.enums import TA_JUSTIFY, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    HRFlowable,
    ListFlowable,
    ListItem,
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)

OUT = Path(__file__).resolve().parent
NAVY = RGBColor(0x11, 0x65, 0x9F)
INK = RGBColor(0x17, 0x2C, 0x3D)
MUTED = RGBColor(0x52, 0x6A, 0x7D)

ACCOUNTS = [
    ["Ravi Kumar", "Supervisor", "supervisor", "1234"],
    ["Anil Reddy", "Driver", "driver1", "1234"],
    ["Suresh Patel", "Bin handler", "handler1", "1234"],
    ["Lakshmi Devi", "Bin handler", "handler2", "1234"],
]


def shade(cell, hex_color):
    tc = cell._tc
    tcPr = tc.get_or_add_tcPr()
    shd = tcPr.makeelement(
        qn("w:shd"),
        {qn("w:fill"): hex_color, qn("w:val"): "clear"},
    )
    tcPr.append(shd)


def add_table(doc, headers, rows):
    table = doc.add_table(rows=1 + len(rows), cols=len(headers))
    table.style = "Table Grid"
    for i, header in enumerate(headers):
        cell = table.rows[0].cells[i]
        cell.text = ""
        p = cell.paragraphs[0]
        run = p.add_run(header)
        run.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
        run.font.size = Pt(11)
        shade(cell, "11659F")
    for r, row in enumerate(rows):
        for c, value in enumerate(row):
            cell = table.rows[r + 1].cells[c]
            cell.text = ""
            p = cell.paragraphs[0]
            run = p.add_run(value)
            run.font.size = Pt(11)
            run.font.color.rgb = INK
            if r % 2 == 1:
                shade(cell, "E9F5FD")
    doc.add_paragraph()
    return table


def heading(doc, text, level=1):
    h = doc.add_heading(text, level=level)
    for run in h.runs:
        run.font.color.rgb = NAVY if level == 1 else INK
    return h


def body(doc, text):
    p = doc.add_paragraph(text)
    p.paragraph_format.space_after = Pt(8)
    for run in p.runs:
        run.font.size = Pt(11)
        run.font.color.rgb = INK
    return p


def bullets(doc, items):
    for item in items:
        p = doc.add_paragraph(item, style="List Bullet")
        for run in p.runs:
            run.font.size = Pt(11)
            run.font.color.rgb = INK


def numbers(doc, items):
    for item in items:
        p = doc.add_paragraph(item, style="List Number")
        for run in p.runs:
            run.font.size = Pt(11)
            run.font.color.rgb = INK


def build_docx(path: Path):
    doc = Document()
    section = doc.sections[0]
    section.top_margin = Inches(0.8)
    section.bottom_margin = Inches(0.8)
    section.left_margin = Inches(0.85)
    section.right_margin = Inches(0.85)
    normal = doc.styles["Normal"]
    normal.font.name = "Calibri"
    normal.font.size = Pt(11)
    normal.font.color.rgb = INK

    title = doc.add_paragraph()
    title.alignment = WD_ALIGN_PARAGRAPH.LEFT
    run = title.add_run("Wastech")
    run.bold = True
    run.font.size = Pt(28)
    run.font.color.rgb = NAVY
    sub = doc.add_paragraph()
    run = sub.add_run("Testing and working guide")
    run.font.size = Pt(16)
    run.font.color.rgb = INK
    meta = doc.add_paragraph()
    run = meta.add_run("Field app  ·  12 December 2026  ·  Demo build")
    run.font.size = Pt(11)
    run.font.color.rgb = MUTED
    run.italic = True

    body(
        doc,
        "This guide explains how the Wastech field app works and how to test every dashboard. "
        "The app is a local demo. There is no server. All records live in a database on the phone. "
        "Test three logins: supervisor, driver, and bin handler. Each person sees only the work that belongs to that role.",
    )

    heading(doc, "1. How the app works", 1)
    body(
        doc,
        "After the splash screen, the app opens the login screen. If someone is already signed in, it opens that person's home dashboard instead.",
    )
    bullets(
        doc,
        [
            "Supervisor sees the whole operation: every open task and open inspection.",
            "Driver sees only the routes and complaints where he is the assigned driver.",
            "Bin handler sees only the routes and complaints where he or she is an assigned handler.",
            "A task has one driver and one or two handlers. They share the same job, but each phone shows only that person's own list.",
            "Weight in kilograms is saved on a task. Pass and Fail stay on the card.",
            "Many actions need an open shift. Tap Start shift on Home before completing work.",
        ],
    )

    heading(doc, "2. Demo accounts", 1)
    body(
        doc,
        "On the login screen, open the Demo login dropdown. Choose a name and role. The username and password fill in. Then tap Login. The password for every account is 1234.",
    )
    add_table(doc, ["Name", "Role", "Username", "Password"], ACCOUNTS)
    body(
        doc,
        "If the phone still shows old names or extra users, close the app completely and open it again. The new demo data loads on the next launch.",
    )

    heading(doc, "3. What you should see first", 1)
    numbers(
        doc,
        [
            "Splash: the Wastech logo, the name, the line “Shift, routes, and bin work”, a loading ring, and “Developed by Ordinet Solutions” at the bottom. All of these sit on the centre line.",
            "Login: Username, Password, Forgot password, the Demo login dropdown, and a Login button.",
            "Choose Ravi Kumar · Supervisor and tap Login. Home says Hello, Ravi.",
        ],
    )

    heading(doc, "4. Supervisor dashboard — Ravi Kumar", 1)
    body(
        doc,
        "Home is titled Operations overview. Check these two numbers before you change any data:",
    )
    add_table(
        doc,
        ["Card", "Expected count", "What it opens"],
        [
            ["Open tasks", "2", "Pending route tasks for the whole team"],
            ["Open inspections", "2", "Inspections that are still pending"],
        ],
    )
    body(doc, "Tap Start shift. The card should change to On duty. Then test each area.")

    heading(doc, "4.1 Routes and weight", 2)
    bullets(
        doc,
        [
            "Pending tasks are Cargo Midday Run and Evening Terminal Top-up. Driver is Anil Reddy. Handlers are Suresh Patel and Lakshmi Devi.",
            "The date filter starts on All dates. Today, This week, This month, and Custom change the Showing line. A custom end date before the start date is blocked.",
            "Completed shows Morning Terminal Clearance and Yard Afternoon Sweep, including today’s completed work.",
            "Kilograms on completed work: wet 42.5 kg, dry 31.2 kg, sanitary 8.4 kg, e-waste 12.0 kg, scrap metal 55.0 kg, hazardous used oil 18.0 kg.",
            "Cargo Midday Run shows dry 9.8 kg · Fail.",
            "Add task asks for a title, a route, one driver, and at least one handler.",
        ],
    )

    heading(doc, "4.2 Inspections", 2)
    bullets(
        doc,
        [
            "Pending: T1 Wet Bin Check and Hazard Yard Audit.",
            "Closed: Cargo Dry Inspection, Scrap Dock Review, and Yesterday Sanitary.",
            "Each card shows bin, stream, date and time, team, and note. The status chip sits on the right of the title.",
            "Add inspection creates a new pending inspection for a driver and at least one handler.",
        ],
    )

    heading(doc, "4.3 Supervisor menu", 2)
    bullets(
        doc,
        [
            "My staff lists Anil, Suresh, and Lakshmi. Ravi is not in this list because he is the supervisor.",
            "Offline bins lists BIN-S-003 and BIN-E-006.",
            "My attendance uses the same date filter. Today’s new shift appears after you start and end it.",
            "Profile saves a name change. Home greets you with the new first name.",
            "Log out returns to the login screen. The back button must not reopen the dashboard.",
        ],
    )

    heading(doc, "5. Driver dashboard — Anil Reddy", 1)
    body(
        doc,
        "Log out, then sign in as driver1. Home says Hello, Anil and My work. The driver uses the same screens as a handler, but only for jobs where he is the driver.",
    )
    add_table(
        doc,
        ["Card", "Expected count", "Meaning"],
        [
            ["My open tasks", "2", "Cargo Midday Run and Evening Terminal Top-up"],
            ["Open complaints", "2", "The two pending inspections where Anil is the driver"],
        ],
    )
    bullets(
        doc,
        [
            "Home has no Quick actions. These must not appear on Home: Add task, Add inspection, My staff.",
            "My staff and Offline bins are only in the supervisor menu.",
            "Routes shows Collect waste.",
            "Collect waste opens QR. Record waste opens only after a successful scan—not from the bin list. A wrong bin shows Not on your route.",
            "The weight screen saves kilograms. A Fail result asks for a photo. A Pass result stores the kilograms on the task.",
            "The Completed tab shows those kilograms.",
            "Complaints opens an assigned inspection. Resolve closes it.",
            "Collect waste should stop if the shift is not started.",
        ],
    )

    heading(doc, "6. Handler dashboards — Suresh and Lakshmi", 1)
    body(
        doc,
        "Log in as handler1 (Suresh Patel), then repeat with handler2 (Lakshmi Devi). The screens match the driver screens. The lists contain only work where that handler is named.",
    )
    bullets(
        doc,
        [
            "Suresh: My open tasks 2 and Open complaints 2.",
            "Lakshmi: My open tasks 2 and Open complaints 2, because she is the second handler on the same jobs.",
            "Collect waste works the same way as for the driver.",
            "A handler cannot create tasks, create inspections, or open My staff and Offline bins.",
        ],
    )

    heading(doc, "7. Shared checks", 1)
    bullets(
        doc,
        [
            "Forgot password: enter the username and the mobile number saved for that user. The demo OTP is 123456. Set a new password and sign in with it.",
            "Date filter empty state tells you to clear the filter or choose a wider range.",
            "Cards keep one layout: title on the left, status on the right, then labelled facts such as Route, Date, Driver, Handlers, Bin, and Weight.",
            "Log out clears the session for every role.",
        ],
    )

    heading(doc, "8. Pass or fail", 1)
    body(doc, "The build passes when all of the following are true.")
    bullets(
        doc,
        [
            "The supervisor sees the whole team and the counts 2 and 2.",
            "The driver and each handler see only their own tasks and complaints.",
            "Kilogram values show on completed tasks, including dry 31.2 kg Pass and the failed dry line (9.8 kg Fail).",
            "Work that needs a shift does not continue while the shift is off.",
            "Log out returns to login and does not keep the old session.",
        ],
    )

    foot = doc.add_paragraph()
    run = foot.add_run("Wastech field demo  ·  Ordinet Solutions  ·  Local data only, no server.")
    run.italic = True
    run.font.size = Pt(10)
    run.font.color.rgb = MUTED
    doc.save(path)


def pdf_styles():
    styles = getSampleStyleSheet()
    styles.add(
        ParagraphStyle(
            "CoverTitle",
            fontName="Times-Bold",
            fontSize=26,
            leading=30,
            textColor=colors.HexColor("#11659F"),
            spaceAfter=4,
        )
    )
    styles.add(
        ParagraphStyle(
            "CoverSub",
            fontName="Times-Roman",
            fontSize=14,
            leading=18,
            textColor=colors.HexColor("#172C3D"),
            spaceAfter=4,
        )
    )
    styles.add(
        ParagraphStyle(
            "Meta",
            fontName="Times-Italic",
            fontSize=10,
            leading=13,
            textColor=colors.HexColor("#526A7D"),
            spaceAfter=12,
        )
    )
    styles.add(
        ParagraphStyle(
            "H1",
            fontName="Times-Bold",
            fontSize=14,
            leading=18,
            textColor=colors.HexColor("#11659F"),
            spaceBefore=14,
            spaceAfter=6,
        )
    )
    styles.add(
        ParagraphStyle(
            "H2",
            fontName="Times-Bold",
            fontSize=12,
            leading=16,
            textColor=colors.HexColor("#172C3D"),
            spaceBefore=10,
            spaceAfter=4,
        )
    )
    styles.add(
        ParagraphStyle(
            "Body",
            fontName="Times-Roman",
            fontSize=11,
            leading=15,
            textColor=colors.HexColor("#172C3D"),
            alignment=TA_JUSTIFY,
            spaceAfter=8,
        )
    )
    styles.add(
        ParagraphStyle(
            "BulletBody",
            fontName="Times-Roman",
            fontSize=11,
            leading=14,
            textColor=colors.HexColor("#172C3D"),
            alignment=TA_LEFT,
        )
    )
    styles.add(
        ParagraphStyle(
            "Th",
            fontName="Times-Bold",
            fontSize=10,
            leading=13,
            textColor=colors.white,
        )
    )
    styles.add(
        ParagraphStyle(
            "Td",
            fontName="Times-Roman",
            fontSize=10,
            leading=13,
            textColor=colors.HexColor("#172C3D"),
        )
    )
    styles.add(
        ParagraphStyle(
            "Footer",
            fontName="Times-Italic",
            fontSize=9,
            leading=12,
            textColor=colors.HexColor("#526A7D"),
            spaceBefore=12,
        )
    )
    return styles


def P(text, style):
    return Paragraph(text, style)


def pdf_table(headers, rows, styles, col_widths):
    data = [[P(h, styles["Th"]) for h in headers]]
    for row in rows:
        data.append([P(cell, styles["Td"]) for cell in row])
    table = Table(data, colWidths=col_widths, hAlign="LEFT")
    style_cmds = [
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#11659F")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Times-Bold"),
        ("BACKGROUND", (0, 1), (-1, 1), colors.HexColor("#F4F9FC")),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#DEEBF3")),
        ("LEFTPADDING", (0, 0), (-1, -1), 6),
        ("RIGHTPADDING", (0, 0), (-1, -1), 6),
        ("TOPPADDING", (0, 0), (-1, -1), 5),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ]
    for i in range(1, len(data)):
        if i % 2 == 0:
            style_cmds.append(
                ("BACKGROUND", (0, i), (-1, i), colors.HexColor("#E9F5FD"))
            )
    table.setStyle(TableStyle(style_cmds))
    return table


def bullets_pdf(items, styles):
    flow = []
    for item in items:
        flow.append(ListItem(P(item, styles["BulletBody"]), leftIndent=12))
    return ListFlowable(
        flow,
        bulletType="bullet",
        start="•",
        leftIndent=16,
        bulletFontName="Times-Roman",
        bulletFontSize=11,
        spaceBefore=2,
        spaceAfter=6,
    )


def numbers_pdf(items, styles):
    flow = []
    for item in items:
        flow.append(ListItem(P(item, styles["BulletBody"]), leftIndent=14))
    return ListFlowable(
        flow,
        bulletType="1",
        leftIndent=18,
        bulletFontName="Times-Roman",
        bulletFontSize=11,
        spaceBefore=2,
        spaceAfter=6,
    )


def build_pdf(path: Path):
    styles = pdf_styles()
    doc = SimpleDocTemplate(
        str(path),
        pagesize=A4,
        leftMargin=18 * mm,
        rightMargin=18 * mm,
        topMargin=16 * mm,
        bottomMargin=16 * mm,
        title="Wastech — Testing and working guide",
        author="Ordinet Solutions",
    )
    story = [
        P("Wastech", styles["CoverTitle"]),
        P("Testing and working guide", styles["CoverSub"]),
        P("Field app  ·  12 December 2026  ·  Demo build", styles["Meta"]),
        HRFlowable(width="100%", thickness=1, color=colors.HexColor("#11659F"), spaceAfter=10),
        P(
            "This guide explains how the Wastech field app works and how to test every dashboard. "
            "The app is a local demo. There is no server. All records live in a database on the phone. "
            "Test three logins: supervisor, driver, and bin handler. Each person sees only the work that belongs to that role.",
            styles["Body"],
        ),
        P("1. How the app works", styles["H1"]),
        P(
            "After the splash screen, the app opens the login screen. If someone is already signed in, it opens that person's home dashboard instead.",
            styles["Body"],
        ),
        bullets_pdf(
            [
                "Supervisor sees the whole operation: every open task and open inspection.",
                "Driver sees only the routes and complaints where he is the assigned driver.",
                "Bin handler sees only the routes and complaints where he or she is an assigned handler.",
                "A task has one driver and one or two handlers. They share the same job, but each phone shows only that person's own list.",
                "Weight in kilograms is saved on a task. Pass and Fail stay on the card.",
                "Many actions need an open shift. Tap Start shift on Home before completing work.",
            ],
            styles,
        ),
        P("2. Demo accounts", styles["H1"]),
        P(
            "On the login screen, open the Demo login dropdown. Choose a name and role. The username and password fill in. Then tap Login. The password for every account is 1234.",
            styles["Body"],
        ),
        pdf_table(
            ["Name", "Role", "Username", "Password"],
            ACCOUNTS,
            styles,
            [45 * mm, 35 * mm, 40 * mm, 30 * mm],
        ),
        Spacer(1, 8),
        P(
            "If the phone still shows old names or extra users, close the app completely and open it again. The new demo data loads on the next launch.",
            styles["Body"],
        ),
        P("3. What you should see first", styles["H1"]),
        numbers_pdf(
            [
                "Splash: the Wastech logo, the name, the line “Shift, routes, and bin work”, a loading ring, and “Developed by Ordinet Solutions” at the bottom. All of these sit on the centre line.",
                "Login: Username, Password, Forgot password, the Demo login dropdown, and a Login button.",
                "Choose Ravi Kumar · Supervisor and tap Login. Home says Hello, Ravi.",
            ],
            styles,
        ),
        P("4. Supervisor dashboard — Ravi Kumar", styles["H1"]),
        P(
            "Home is titled Operations overview. Check these two numbers before you change any data:",
            styles["Body"],
        ),
        pdf_table(
            ["Card", "Expected count", "What it opens"],
            [
                ["Open tasks", "2", "Pending route tasks for the whole team"],
                ["Open inspections", "2", "Inspections that are still pending"],
            ],
            styles,
            [40 * mm, 35 * mm, 75 * mm],
        ),
        Spacer(1, 8),
        P("Tap Start shift. The card should change to On duty. Then test each area.", styles["Body"]),
        P("4.1 Routes and weight", styles["H2"]),
        bullets_pdf(
            [
                "Pending tasks are Cargo Midday Run and Evening Terminal Top-up. Driver is Anil Reddy. Handlers are Suresh Patel and Lakshmi Devi.",
                "The date filter starts on All dates. Today, This week, This month, and Custom change the Showing line. A custom end date before the start date is blocked.",
                "Completed shows Morning Terminal Clearance and Yard Afternoon Sweep, including today’s completed work.",
                "Kilograms on completed work: wet 42.5 kg, dry 31.2 kg, sanitary 8.4 kg, e-waste 12.0 kg, scrap metal 55.0 kg, hazardous used oil 18.0 kg.",
                "Cargo Midday Run shows dry 9.8 kg · Fail.",
                "Add task asks for a title, a route, one driver, and at least one handler.",
            ],
            styles,
        ),
        P("4.2 Inspections", styles["H2"]),
        bullets_pdf(
            [
                "Pending: T1 Wet Bin Check and Hazard Yard Audit.",
                "Closed: Cargo Dry Inspection, Scrap Dock Review, and Yesterday Sanitary.",
                "Each card shows bin, stream, date and time, team, and note. The status chip sits on the right of the title.",
                "Add inspection creates a new pending inspection for a driver and at least one handler.",
            ],
            styles,
        ),
        P("4.3 Supervisor menu", styles["H2"]),
        bullets_pdf(
            [
                "My staff lists Anil, Suresh, and Lakshmi. Ravi is not in this list because he is the supervisor.",
                "Offline bins lists BIN-S-003 and BIN-E-006.",
                "My attendance uses the same date filter. Today’s new shift appears after you start and end it.",
                "Profile saves a name change. Home greets you with the new first name.",
                "Log out returns to the login screen. The back button must not reopen the dashboard.",
            ],
            styles,
        ),
        P("5. Driver dashboard — Anil Reddy", styles["H1"]),
        P(
            "Log out, then sign in as driver1. Home says Hello, Anil and My work. The driver uses the same screens as a handler, but only for jobs where he is the driver.",
            styles["Body"],
        ),
        pdf_table(
            ["Card", "Expected count", "Meaning"],
            [
                ["My open tasks", "2", "Cargo Midday Run and Evening Terminal Top-up"],
                ["Open complaints", "2", "The two pending inspections where Anil is the driver"],
            ],
            styles,
            [40 * mm, 32 * mm, 78 * mm],
        ),
        Spacer(1, 8),
        bullets_pdf(
            [
                "Home has no Quick actions. These must not appear on Home: Add task, Add inspection, My staff.",
                "My staff and Offline bins are only in the supervisor menu.",
                "Routes shows Collect waste.",
                "Collect waste opens QR. Record waste opens only after a successful scan—not from the bin list. A wrong bin shows Not on your route.",
                "The weight screen saves kilograms. A Fail result asks for a photo. A Pass result stores the kilograms on the task.",
                "The Completed tab shows those kilograms.",
                "Complaints opens an assigned inspection. Resolve closes it.",
                "Collect waste should stop if the shift is not started.",
            ],
            styles,
        ),
        P("6. Handler dashboards — Suresh and Lakshmi", styles["H1"]),
        P(
            "Log in as handler1 (Suresh Patel), then repeat with handler2 (Lakshmi Devi). The screens match the driver screens. The lists contain only work where that handler is named.",
            styles["Body"],
        ),
        bullets_pdf(
            [
                "Suresh: My open tasks 2 and Open complaints 2.",
                "Lakshmi: My open tasks 2 and Open complaints 2, because she is the second handler on the same jobs.",
                "Collect waste works the same way as for the driver.",
                "A handler cannot create tasks, create inspections, or open My staff and Offline bins.",
            ],
            styles,
        ),
        P("7. Shared checks", styles["H1"]),
        bullets_pdf(
            [
                "Forgot password: enter the username and the mobile number saved for that user. The demo OTP is 123456. Set a new password and sign in with it.",
                "Date filter empty state tells you to clear the filter or choose a wider range.",
                "Cards keep one layout: title on the left, status on the right, then labelled facts such as Route, Date, Driver, Handlers, Bin, and Weight.",
                "Log out clears the session for every role.",
            ],
            styles,
        ),
        P("8. Pass or fail", styles["H1"]),
        P("The build passes when all of the following are true.", styles["Body"]),
        bullets_pdf(
            [
                "The supervisor sees the whole team and the counts 2 and 2.",
                "The driver and each handler see only their own tasks and complaints.",
                "Kilogram values show on completed tasks, including dry 31.2 kg Pass and the failed dry line (9.8 kg Fail).",
                "Work that needs a shift does not continue while the shift is off.",
                "Log out returns to login and does not keep the old session.",
            ],
            styles,
        ),
        P("Wastech field demo  ·  Ordinet Solutions  ·  Local data only, no server.", styles["Footer"]),
    ]

    def footer(canvas, doc_):
        canvas.saveState()
        canvas.setStrokeColor(colors.HexColor("#DEEBF3"))
        canvas.setLineWidth(0.6)
        canvas.line(18 * mm, 12 * mm, A4[0] - 18 * mm, 12 * mm)
        canvas.setFont("Times-Roman", 9)
        canvas.setFillColor(colors.HexColor("#526A7D"))
        canvas.drawString(18 * mm, 7 * mm, "Wastech  ·  Testing and working guide")
        canvas.drawRightString(A4[0] - 18 * mm, 7 * mm, str(doc_.page))
        canvas.restoreState()

    doc.build(story, onFirstPage=footer, onLaterPages=footer)


if __name__ == "__main__":
    docx_path = OUT / "Wastech-Testing-and-Working.docx"
    pdf_path = OUT / "Wastech-Testing-and-Working.pdf"
    build_docx(docx_path)
    build_pdf(pdf_path)
    print(docx_path)
    print(pdf_path)
