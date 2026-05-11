import express from "express";

const app = express();
const port = process.env.PORT || 3000;
const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://localhost:8000";

app.get("/", (_req, res) => {
  res.send(`
    <html>
      <head>
        <title>Dummy Showcase Frontend</title>
        <style>
          body { font-family: Helvetica, sans-serif; margin: 40px; background: #f4f8fb; color: #102a43; }
          .card { background: white; padding: 24px; border-radius: 12px; max-width: 720px; box-shadow: 0 10px 20px rgba(16,42,67,.08); }
          h1 { margin-top: 0; }
        </style>
      </head>
      <body>
        <div class="card">
          <h1>Dummy AWS Showcase</h1>
          <p>This frontend is intentionally simple and safe for public portfolio publishing.</p>
          <p>Configured API URL: <strong>${apiUrl}</strong></p>
        </div>
      </body>
    </html>
  `);
});

app.listen(port, () => {
  console.log(`frontend listening on port ${port}`);
});
