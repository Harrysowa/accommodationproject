// chatroutes.js - Chat Room Routes (WebSockets)
const express = require("express");
const router = express.Router();
const db = require("../db");

// Get all messages for a specific property
// GET /api/chat/:propertyId
router.get("/:propertyId", (req, res) => {
  const { propertyId } = req.params;

  const sql = `
    SELECT c.*, 
           CASE 
             WHEN c.sender_role = 'tenant' THEN t.name
             WHEN c.sender_role = 'landlord' THEN l.name
             ELSE 'Unknown'
           END AS sender_name
    FROM chats c
    LEFT JOIN tenants t ON c.sender_role = 'tenant' AND c.sender_id = t.id
    LEFT JOIN landlords l ON c.sender_role = 'landlord' AND c.sender_id = l.id
    WHERE c.property_id = ?
    ORDER BY c.timestamp ASC
  `;

  db.query(sql, [propertyId], (err, rows) => {
    if (err) {
      console.error("Chat fetch error:", err);
      return res
        .status(500)
        .json({ success: false, message: "Chat fetch error" });
    }

    console.log("Fetched chat rows:", rows);
    res.json({ success: true, messages: rows });
  });
});

// Post a new message
router.post("/", (req, res) => {
  const { property_id, sender_id, sender_role, message } = req.body;

  if (!property_id || !sender_id || !sender_role || !message) {
    return res.status(400).json({ success: false, message: "Missing fields" });
  }

  const sql = `INSERT INTO chats (property_id, sender_id, sender_role, message) VALUES (?, ?, ?, ?)`;
  db.query(
    sql,
    [property_id, sender_id, sender_role, message],
    (err, result) => {
      if (err) {
        console.error("Chat insert error:", err);
        return res
          .status(500)
          .json({ success: false, message: "Server error" });
      }

      res.status(200).json({ success: true, message: "Message sent" });
    }
  );
});

module.exports = router;

