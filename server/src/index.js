import app from './app.js';

const PORT = Number(process.env.PORT) || 5000;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`KinoGo Movie API ажиллаж байна:`);
  console.log(`  Энэ компьютер / Chrome:  http://localhost:${PORT}/health`);
  console.log(`  Android эмулятор:        http://10.0.2.2:${PORT}/health`);
});
