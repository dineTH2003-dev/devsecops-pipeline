// Deliberately vulnerable. Must be blocked by the public rule packs.
const express = require("express");
const { Sequelize } = require("sequelize");

const app = express();
const sequelize = new Sequelize("sqlite::memory:");

app.get("/quotes", (req, res) => {
  sequelize.query("SELECT price FROM quotes WHERE zone = '" + req.query.zone + "'").then((rows) => res.json(rows));
});
