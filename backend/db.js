const mysql = require("mysql2"); // Using MariaDB

const db = mysql.createConnection({
  host: "localhost",
  user: "root",
  password: "Gh0107", // Add your MariaDB root password if set
  database: "accommodation_db",
  port: 3310, // Ensure it's the correct port for MariaDB
});

db.connect((err) => {
  if (err) {
    console.error("Database connection failed:", err);
  } else {
    console.log("Connected to MariaDB successfully");
  }
});

db.on("error", (err) => {
  console.error("Database error:", err);
  // Optionally reconnect or exit process
});

module.exports = db;