const express = require("express");
const cors = require("cors");
const bodyParser = require("body-parser");
const http = require("http");
const { Server } = require("socket.io");
require("dotenv").config(); 

const authroutes = require("./routes/authroutes"); 
const paymentRoutes = require("./routes/paymentroutes");
const walletRoutes = require("./routes/walletroutes");
const chatRoutes = require("./routes/chatroutes");


const app = express();
const server = http.createServer(app);
const io = new Server(server, { cors: { origin: "*" } });
const PORT = process.env.PORT || 5000; 

// Middleware
app.use(cors());
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));


// Routes
console.log("Routes loaded....")
app.use("/api/auth", authroutes); // Attach the authentication routes
app.use("/api/payments", paymentRoutes);
app.use("/api/wallet", walletRoutes);
app.use("/api/chat", chatRoutes);
app.get('/api/test', (req, res)=> {
  res.send("API is working")
})

// WebSockets for Real-Time Chat
io.on('connection', (socket) => {
    console.log('User connected:', socket.id);

    socket.on('sendMessage', (data) => {
        const { property_name, sender, role, message } = data;

        db.query('INSERT INTO chat (property_name, sender, role, message) VALUES (?, ?, ?, ?)', 
            [property_name, sender, role, message], (err, result) => {
                if (!err) {
                    io.emit('receiveMessage', data); // Broadcast message to all clients
                }
            }
        );
    });

    socket.on('disconnect', () => {
        console.log('User disconnected:', socket.id);
    });
});

// Default route (optional)
app.get("/api/test", (req, res) => {
  res.send("Accommodation Backend is Running...");
});

// Start Server
server.listen(PORT, "0.0.0.0", () => {
  console.log(`Server running on port ${PORT}`);
});

