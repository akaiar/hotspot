/**
 * MikroTik Hotspot Web Interface Server
 * This server serves the HTML pages and provides API endpoints for the hotspot system
 */

const express = require('express');
const path = require('path');
const { router } = require('./mikrotik_hotspot_api');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware to parse JSON bodies
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Serve static files from the root directory
app.use(express.static(path.join(__dirname)));

// Use the MikroTik API routes
app.use(router);

// Routes for HTML pages
app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, 'hotspot_login.html'));
});

app.get('/login', (req, res) => {
    res.sendFile(path.join(__dirname, 'hotspot_login.html'));
});

app.get('/logout', (req, res) => {
    res.sendFile(path.join(__dirname, 'hotspot_logout.html'));
});

app.get('/status', (req, res) => {
    res.sendFile(path.join(__dirname, 'hotspot_status.html'));
});

// Start the server
app.listen(PORT, () => {
    console.log(`MikroTik Hotspot Interface server running on http://localhost:${PORT}`);
    console.log('Available pages:');
    console.log('- Login: http://localhost:' + PORT + '/login');
    console.log('- Logout: http://localhost:' + PORT + '/logout');
    console.log('- Status: http://localhost:' + PORT + '/status');
});