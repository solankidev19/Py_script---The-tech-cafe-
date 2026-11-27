from flask import Flask, render_template, request, redirect, url_for, session, flash
import pyodbc
from datetime import datetime
import uuid
import smtplib
from email.mime.text import MIMEText


app = Flask(__name__)
app.secret_key = "super_secret_key"

# ---------------- DATABASE CONNECTION ----------------
def get_connection():
    return pyodbc.connect(
        "DRIVER={ODBC Driver 17 for SQL Server};"
        "SERVER=DESKTOP-EDEJQQL\\SQLEXPRESS;"   
        "DATABASE=cafe_db;"
        "Trusted_Connection=yes;"
    )
    

# ---------------- HOME PAGE ----------------
@app.route("/")
@app.route("/home")
def home():
    return render_template("index.html")

# ---------------- ABOUT PAGE ----------------
@app.route("/about")
def about():
    return render_template("about.html")

# ---------------- MENU PAGE ----------------
@app.route("/menu")
def menu():
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM menubkp")
    rows = cursor.fetchall()
    columns = [col[0] for col in cursor.description]
    items = [dict(zip(columns, row)) for row in rows]
    menu_sections = {  # Dict  of section -> list of items
        "beverages": [],
        "signature": [],
        "sandwiches": [],
        "desserts": [],
        "other": [],
    }
    for item in items:
        category = (
            item.get("type")
            or item.get("category")
            or item.get("category_name")
            or ""
        )
        norm = str(category).strip().lower()
        if norm in {"beverages", "beverage", "drinks", "drink"}:
            key = "beverages"
        elif norm in {"signature", "signatures", "special", "specials"}:
            key = "signature"
        elif norm in {"food", "sandwiches", "sandwichies", "savory", "savoury"}:
            key = "sandwiches"
        elif norm in {"dessert", "desserts", "sweet", "sweets", "bakery"}:
            key = "desserts"
        else:
            key = "other"
        menu_sections[key].append(item)
    conn.close()
    return render_template("menu.html", menu_sections=menu_sections)


@app.route("/add_to_cart/<int:item_id>", methods=["POST"])
def add_to_cart(item_id):

    quantity = int(request.form["quantity"])

    user_id = session.get("user_id")
    session_id = session.get("session_id")

    if not session_id:
        session["session_id"] = str(uuid.uuid4())
        session_id = session["session_id"]

    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("""
        INSERT INTO Cart (user_id, item_id, quantity, session_id)
        VALUES (?, ?, ?, ?)
    """, (user_id, item_id, quantity, session_id))

    conn.commit()
    conn.close()

    return redirect("\\menu")

@app.route("/cart")
def cart():
    return render_template("cart.html")

@app.route("/checkout")
def checkout():
    return render_template("checkout.html")

@app.route("/place_order")
def place_order():
    session_id = session.get("session_id")
    if not session_id:
        flash("Your cart is empty.")
        return redirect(url_for("cart"))

    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("""
        SELECT m.id, m.price, c.quantity
        FROM Cart c
        JOIN menubkp m ON c.item_id = m.id
        WHERE c.session_id=?
    """, (session_id,))

    cart_items = cursor.fetchall()
    if not cart_items:
        conn.close()
        flash("Your cart is empty.")
        return redirect(url_for("cart"))

    total = sum(item.price * item.quantity for item in cart_items)

    cursor.execute("SELECT TOP 1 id FROM Users WHERE email=?", ("guest@pyscript.local",))
    guest_user = cursor.fetchone()
    if guest_user:
        guest_user_id = guest_user.id
    else:
        cursor.execute(
            "INSERT INTO Users (name, email, password) VALUES (?, ?, ?)",
            ("Guest", "guest@pyscript.local", str(uuid.uuid4())),
        )
        conn.commit()
        cursor.execute("SELECT @@IDENTITY")
        guest_user_id = cursor.fetchone()[0]

    cursor.execute("INSERT INTO Orders (user_id, total_amount) VALUES (?,?)",
                   (guest_user_id, total))
    conn.commit()

    cursor.execute("SELECT @@IDENTITY")
    order_id = cursor.fetchone()[0]

    for item in cart_items:
        cursor.execute("""
            INSERT INTO OrderItems (order_id, item_id, quantity, price)
            VALUES (?, ?, ?, ?)
        """, (order_id, item.id, item.quantity, item.price))

    cursor.execute("DELETE FROM Cart WHERE session_id=?", (session_id,))
    conn.commit()
    conn.close()

    return redirect(url_for("menu"))

@app.route("/contact_submit", methods=["POST"])
def contact_submit():

    name = request.form["name"]
    email = request.form["email"]
    message = request.form["message"]

    msg = MIMEText(message)
    msg["Subject"] = f"Contact from {name}"
    msg["From"] = email
    msg["To"] = "pyscripttechcafe@gmail.com"

    server = smtplib.SMTP_SSL("smtp.gmail.com", 465)
    server.login("yourgmail@gmail.com", "your_app_password")
    server.sendmail(email, "pyscript@gmail.com", msg.as_string())
    server.quit()

    flash("Message Sent Successfully")
    return redirect(url_for("contactus"))

# ---------------- FRANCHISE PAGE ----------------
@app.route("/franchises")
def franchise():
    return render_template("franchises.html")

# ---------------- CONTACT US PAGE ----------------
@app.route("/contactus", methods=["GET", "POST"])
def contactus():
    if request.method == "POST":
        name = request.form["name"]
        email = request.form["email"]
        message = request.form["message"]

        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO contact_messages (name, email, message) VALUES (?, ?, ?)",
            (name, email, message)
        )
        conn.commit()
        conn.close()

        flash("Message sent successfully!", "success")
        return redirect(url_for("contactus"))

    return render_template("contactus.html")

# ---------------- FEEDBACK PAGE ----------------
@app.route("/feedback", methods=["GET", "POST"])
def feedback():
    if request.method == "POST":
        name = request.form["name"]
        rating = request.form["rating"]
        feedback_text = request.form["feedback"]

        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO feedback (name, rating, feedback) VALUES (?, ?, ?)",
            (name, rating, feedback_text)
        )
        conn.commit()
        conn.close()

        flash("Thank you for your feedback!", "success")
        return redirect(url_for("feedback"))

    return render_template("feedback.html")
# ---------------- RUN APP ----------------
if __name__ == "__main__":
    app.run(debug=True)
