// walletroutes.js - Wallet System Routes
const express = require("express");
const router = express.Router();
const db = require('../db'); // ✅ CORRECT

router.get("/tenant-phone/:id", async (req, res) => {
  const tenantId = req.params.id;
  try {
    const [rows] = await db.query("SELECT phone FROM tenants WHERE id = ?", [
      tenantId,
    ]);
    if (rows.length > 0) {
      res.json({ phone: rows[0].phone });
    } else {
      res.status(404).json({ error: "Tenant not found" });
    }
  } catch (error) {
    console.error("Error fetching tenant phone:", error);
    res.status(500).json({ error: "Internal server error" });
  }
});

// Deposit money into wallet
router.post("/deposit", (req, res) => {
  const { tenant_id, amount } = req.body;
  if (!tenant_id || !amount)
    return res.status(400).json({ error: "All fields are required" });

  db.query(
    "UPDATE wallet SET balance = balance + ? WHERE tenant_id = ?",
    [amount, tenant_id],
    (err, result) => {
      if (err) return res.status(500).json({ error: err.message });
      res.json({ message: "Deposit successful" });
    }
  );
});


// Pay rent using wallet balance
router.post("/pay-from-wallet", (req, res) => {
  const { tenant_id, amount } = req.body;
  if (!tenant_id || !amount)
    return res.status(400).json({ error: "All fields are required" });

  db.query(
    "SELECT balance FROM wallet WHERE tenant_id = ?",
    [tenant_id],
    (err, results) => {
      if (err) return res.status(500).json({ error: err.message });
      if (results.length === 0 || results[0].balance < amount) {
        return res.status(400).json({ error: "Insufficient balance" });
      }

      db.query(
        "UPDATE wallet SET balance = balance - ? WHERE tenant_id = ?",
        [amount, tenant_id],
        (err, updateResult) => {
          if (err) return res.status(500).json({ error: err.message });

          // Save transaction record
          db.query(
            "INSERT INTO payments (tenant_id, amount, method) VALUES (?, ?, ?)",
            [tenant_id, amount, "wallet"],
            (err, paymentResult) => {
              if (err) return res.status(500).json({ error: err.message });
              res.json({ message: "Payment successful" });
            }
          );
        }
      );
    }
  );
});

// View wallet balance
router.get("/balance/:tenant_id", (req, res) => {
  const { tenant_id } = req.params;
  db.query(
    "SELECT balance FROM wallet WHERE tenant_id = ?",
    [tenant_id],
    (err, result) => {
      if (err) return res.status(500).json({ error: err.message });
      res.json({ balance: result.length > 0 ? result[0].balance : 0 });
    }
  );
});

module.exports = router;
