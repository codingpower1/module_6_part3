const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

app.get('/', (req, res) => {
    res.send(`
        <html>
        <head><title>Pixel River Financial Bank Application</title></head>
        <body style="font-family: Arial;">
            <h1>Pixel River Financial Bank Application</h1>
            <h2>Transactions Microservice</h2>
            <p>Status: Online</p>
            <p>This microservice handles the transaction grouping.</p>
        </body>
        </html>
    `);
});

app.listen(PORT, () => {
    console.log(`Transactions service running on port ${PORT}`);
});