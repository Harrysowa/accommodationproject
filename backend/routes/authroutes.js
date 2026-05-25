// authroutes.js – Landlord & Tenant Authentication, Property Endpoints, and Password Reset
const express = require("express");
const bcrypt = require("bcryptjs");
const crypto = require("crypto");
const nodemailer = require("nodemailer");
const db = require("../db");
const router = express.Router();
require("dotenv").config();

// Configure email transport (adjust with your SMTP settings)
const transporter = nodemailer.createTransport({
  host: process.env.SMTP_HOST,
  port: process.env.SMTP_PORT,
  secure: process.env.SMTP_SECURE === "true",
  auth: {
    user: process.env.SMTP_USER,
    pass: process.env.SMTP_PASS,
  },
});

// ─────────────────────── Landlord Registration ───────────────────────
router.post("/register-landlord", async (req, res) => {
  const { name, property_name, phone, password } = req.body;
  if (!name || !property_name || !phone || !password) {
    return res
      .status(400)
      .json({ success: false, message: "All fields are required." });
  }
  try {
    const hashed = await bcrypt.hash(password, 10);
    db.query(
      "INSERT INTO landlords (name, phone, password) VALUES (?, ?, ?)",
      [name, phone, hashed],
      (ladErr, ladRes) => {
        if (ladErr)
          return res
            .status(500)
            .json({ success: false, message: "Server error." });
        const landlordId = ladRes.insertId;
        db.query(
          "INSERT INTO properties (name, landlord_id) VALUES (?, ?)",
          [property_name, landlordId],
          (err) => {
            if (err && err.code !== "ER_DUP_ENTRY") console.error(err);
            res.json({
              success: true,
              message: "Landlord registered successfully.",
            });
          }
        );
      }
    );
  } catch (err) {
    res.status(500).json({ success: false, message: "Server error." });
  }
});

// ─────────────────────── Landlord Login ───────────────────────
router.post("/login-landlord", (req, res) => {
  const { name, property_name, password } = req.body;
  console.log("Login attempt:", { name, property_name, password }); // ← Debug log

  if (!name || !property_name || !password) {
    return res
      .status(400)
      .json({ success: false, message: "All fields are required." });
  }

  const sql = `
    SELECT l.id AS landlord_id, l.password, p.id AS property_id
    FROM landlords l
    JOIN properties p ON p.landlord_id = l.id
    WHERE l.name = ? AND p.name = ?
  `;

  db.query(sql, [name, property_name], async (err, results) => {
    if (err) {
      console.log("DB error:", err); // ← Debug log
      return res.status(500).json({ success: false, message: "Server error." });
    }

    if (!results.length) {
      console.log("No matching landlord/property found"); // ← Debug log
      return res
        .status(401)
        .json({ success: false, message: "Invalid credentials." });
    }

    const user = results[0];
    console.log("Found user:", user); // ← Debug log

    const match = await bcrypt.compare(password, user.password);
    if (!match) {
      console.log("Password mismatch"); // ← Debug log
      return res
        .status(401)
        .json({ success: false, message: "Invalid credentials." });
    }

    res.json({
      success: true,
      data: {
        landlord_id: user.landlord_id,
        property_id: user.property_id,
        name,
      },
    });
  });
});


// ─────────────────────── Tenant Registration ───────────────────────
router.post("/register-tenant", async (req, res) => {
  const { name, phone, password, room_number, property_id } = req.body;
  if (!name || !phone || !password || !room_number || !property_id) {
    return res
      .status(400)
      .json({ success: false, message: "All fields are required." });
  }
  try {
    const hashed = await bcrypt.hash(password, 10);
    db.query(
      "INSERT INTO tenants (name, phone, password, room_number, property_id) VALUES (?, ?, ?, ?, ?)",
      [name, phone, hashed, room_number, property_id],
      (err) => {
        if (err)
          return res
            .status(500)
            .json({ success: false, message: "Server error." });
        res.json({ success: true, message: "Tenant registered successfully." });
      }
    );
  } catch (err) {
    res.status(500).json({ success: false, message: "Server error." });
  }
});

// ─────────────────────── Tenant Login ───────────────────────
router.post("/login-tenant", (req, res) => {
  const { name, property_id, password } = req.body;
  if (!name || !property_id || !password) {
    return res
      .status(400)
      .json({ success: false, message: "All fields are required." });
  }
  db.query(
    "SELECT id, password, phone FROM tenants WHERE name = ? AND property_id = ?",
    [name, property_id],
    async (err, results) => {
      if (err)
        return res
          .status(500)
          .json({ success: false, message: "Server error." });
      if (!results.length)
        return res
          .status(401)
          .json({ success: false, message: "Invalid credentials." });
      const t = results[0];
      const match = await bcrypt.compare(password, t.password);
      if (!match)
        return res
          .status(401)
          .json({ success: false, message: "Invalid credentials." });
      res.json({
        success: true,
        data: {
          id: t.id,
          name: name, // or t.name if you select it in the query
          phone: t.phone,
          property_id,
        },
      });
    }
  );
});

// ─────────────────────── Properties List ───────────────────────
router.get("/properties", (req, res) => {
  db.query("SELECT id, name FROM properties", (err, rows) => {
    if (err)
      return res.status(500).json({ success: false, message: "Server error." });
    res.json({ success: true, properties: rows });
  });
});

// ─────────────────────── Password Reset: Request OTP ───────────────────────
router.post("/forgot-password", (req, res) => {
  const { email } = req.body;
  if (!email)
    return res
      .status(400)
      .json({ success: false, message: "Email is required." });

  // Generate reset token
  const token = crypto.randomBytes(20).toString("hex");
  const expires = Date.now() + 3600000; // 1 hour

  // Store token
  db.query(
    "INSERT INTO password_resets (email, token, expires) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE token=?, expires=?",
    [email, token, expires, token, expires],
    (err) => {
      if (err)
        return res
          .status(500)
          .json({ success: false, message: "Server error." });

      // Send email
      const resetUrl = `${process.env.FRONTEND_URL}/reset-password?token=${token}`;
      const mailOpts = {
        from: process.env.SMTP_FROM,
        to: email,
        subject: "Password Reset",
        text: `Click to reset your password: ${resetUrl}`,
      };
      transporter.sendMail(mailOpts, (mailErr) => {
        if (mailErr) console.error("Mail error:", mailErr);
        res.json({ success: true, message: "Reset link sent to email." });
      });
    }
  );
});

// ─────────────────────── Password Reset: Perform Reset ───────────────────────
router.post("/reset-password", (req, res) => {
  const { token, newPassword } = req.body;
  if (!token || !newPassword)
    return res
      .status(400)
      .json({ success: false, message: "All fields are required." });

  // Validate token
  db.query(
    "SELECT email FROM password_resets WHERE token=? AND expires> ?",
    [token, Date.now()],
    async (err, results) => {
      if (err)
        return res
          .status(500)
          .json({ success: false, message: "Server error." });
      if (!results.length)
        return res
          .status(400)
          .json({ success: false, message: "Invalid or expired token." });

      const email = results[0].email;
      const hashed = await bcrypt.hash(newPassword, 10);
      // Update user password (landlord or tenant)
      db.query(
        "UPDATE landlords SET password=? WHERE phone=?",
        [hashed, email],
        (lErr, lRes) => {
          db.query(
            "UPDATE tenants SET password=? WHERE phone=?",
            [hashed, email],
            (tErr) => {
              if (lErr && tErr) {
                console.error("Password update error:", lErr || tErr);
                return res
                  .status(500)
                  .json({ success: false, message: "Server error." });
              }
              res.json({
                success: true,
                message: "Password reset successfully.",
              });
            }
          );
        }
      );
    }
  );
});

module.exports = router;
