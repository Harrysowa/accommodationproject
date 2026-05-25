const express = require("express");
const axios = require("axios");
const db = require("../db");
const router = express.Router();
require("dotenv").config();

const {
  MPESA_CONSUMER_KEY,
  MPESA_CONSUMER_SECRET,
  MPESA_SHORTCODE,
  MPESA_PASSKEY,
  CALLBACK_URL,
} = process.env;

// ────────────────────────── Helpers ──────────────────────────
async function getMpesaAccessToken() {
  const auth = Buffer.from(
    `${MPESA_CONSUMER_KEY}:${MPESA_CONSUMER_SECRET}`
  ).toString("base64");

  const { data } = await axios.get(
    "https://sandbox.safaricom.co.ke/oauth/v1/generate?grant_type=client_credentials",
    { headers: { Authorization: `Basic ${auth}` } }
  );

  return data.access_token;
}

function formatPhone(msisdn) {
  if (msisdn.startsWith("0")) {
    return "254" + msisdn.substring(1);
  }
  return msisdn;
}

// ────────────────────── STK PUSH ──────────────────────
router.post("/pay", async (req, res) => {
  const { tenant_id, phone, amount } = req.body;
  if (!tenant_id || !phone || !amount) {
    return res
      .status(400)
      .json({ error: "Missing tenant_id, phone, or amount" });
  }

  try {
    const token = await getMpesaAccessToken();
    const timestamp = new Date()
      .toISOString()
      .replace(/[-T:]/g, "")
      .split(".")[0];
    const password = Buffer.from(
      `${MPESA_SHORTCODE}${MPESA_PASSKEY}${timestamp}`
    ).toString("base64");

    const payload = {
      BusinessShortCode: MPESA_SHORTCODE,
      Password: password,
      Timestamp: timestamp,
      TransactionType: "CustomerPayBillOnline",
      Amount: amount,
      PartyA: formatPhone(phone),
      PartyB: MPESA_SHORTCODE,
      PhoneNumber: formatPhone(phone),
      CallBackURL: CALLBACK_URL,
      AccountReference: `wallet-${tenant_id}`,
      TransactionDesc: "Tenant Wallet Deposit",
    };

    const { data } = await axios.post(
      "https://sandbox.safaricom.co.ke/mpesa/stkpush/v1/processrequest",
      payload,
      { headers: { Authorization: `Bearer ${token}` } }
    );

    if (data.ResponseCode === "0") {
      return res.json({ success: true, message: "STK Push sent successfully" });
    }

    return res.status(500).json({ error: "STK Push failed", details: data });
  } catch (error) {
    console.error("STK Push error:", error);
    return res
      .status(500)
      .json({ error: "STK Push request error", details: error.message });
  }
});

// ────────────────────── M-PESA CALLBACK ──────────────────────
router.post("/callback", (req, res) => {
  const cb = req.body.Body?.stkCallback;
  if (!cb) return res.status(400).json({ error: "Invalid callback payload" });

  if (cb.ResultCode !== 0) {
    console.error("M-Pesa Transaction Failed:", cb.ResultDesc);
    return res.status(200).json({ success: true });
  }

  const items = cb.CallbackMetadata.Item;
  const amount = items.find((i) => i.Name === "Amount")?.Value;
  const receipt = items.find((i) => i.Name === "MpesaReceiptNumber")?.Value;
  const phone = items.find((i) => i.Name === "PhoneNumber")?.Value;
  const accountRef = cb.MerchantRequestID || "";

  if (!accountRef.startsWith("wallet-")) {
    console.error("Invalid MerchantRequestID format:", accountRef);
    return res.status(200).json({ success: true });
  }

  const tenantId = parseInt(accountRef.split("-")[1], 10);
  if (isNaN(tenantId)) {
    console.error("Invalid tenantId in MerchantRequestID:", accountRef);
    return res.status(200).json({ success: true });
  }

  try {
    db.query(
      "INSERT INTO wallet_transactions (tenant_id, amount, method, receipt) VALUES (?, ?, ?, ?)",
      [tenantId, amount, "mpesa", receipt],
      (err) => {
        if (err) {
          console.error("Txn insert error:", err);
          return res.status(200).json({ success: true });
        }

        db.query(
          "INSERT INTO wallets (tenant_id, balance) VALUES (?, ?) ON DUPLICATE KEY UPDATE balance = balance + ?",
          [tenantId, amount, amount],
          (err2) => {
            if (err2) {
              console.error("Balance update error:", err2);
              return res.status(200).json({ success: true });
            }
            res.status(200).json({ success: true });
          }
        );
      }
    );
  } catch (error) {
    console.error("Callback processing error:", error);
    res.status(200).json({ success: true });
  }
});

// ────────────────────── FETCH LANDLORD TENANTS ──────────────────────
router.get("/landlord/:landlordId/tenants", (req, res) => {
  const { landlordId } = req.params;
  const sql = `
    SELECT 
      t.id AS tenant_id, 
      t.name, 
      t.room_number, 
      t.phone, 
      t.status,
      JSON_ARRAYAGG(
        JSON_OBJECT(
          'month', DATE_FORMAT(p.date, '%Y-%m'),
          'amount', p.amount
        )
      ) AS payments
    FROM tenants t
    LEFT JOIN payments p ON t.id = p.tenant_id
    WHERE t.property_id IN (
      SELECT id FROM properties WHERE landlord_id = ?
    )
    GROUP BY t.id, t.name, t.room_number, t.phone, t.status
  `;
  db.query(sql, [landlordId], (err, rows) => {
    if (err) {
      console.error("Landlord tenant fetch error:", err);
      return res.status(500).json({ error: "Failed to fetch tenants" });
    }
    console.log("Tenants:", rows);
    res.json({ tenants: rows });
  });
});
// Fetch tenant payments
router.get("/tenant/:tenantId", (req, res) => {
  const { tenantId } = req.params;
  const sql = `
    SELECT amount, method, DATE_FORMAT(date, '%Y-%m-%d') as date
    FROM (
      SELECT amount, method, date FROM payments WHERE tenant_id = ?
      UNION ALL
      SELECT amount, method, created_at AS date FROM wallet_transactions WHERE tenant_id = ?
    ) AS all_payments
    ORDER BY date DESC
    LIMIT 10
  `;
  db.query(sql, [tenantId, tenantId], (err, rows) => {
    if (err) {
      console.error("Payment fetch error:", err);
      return res.status(500).json({ error: err.message });
    }
    console.log("Payments:", rows);
    res.json({ payments: rows });
  });
});

module.exports = router;
