'use strict';

const { Router } = require('express');
const { body }   = require('express-validator');

const verifyToken      = require('../middleware/verifyToken');
const eventController  = require('../controllers/eventController');

const router = Router();

// ── Validasi POST /api/events ──────────────────────────────────
const createEventValidation = [
  body('judul').notEmpty().withMessage('Judul wajib diisi.'),
  body('nama_lokasi').notEmpty().withMessage('Nama lokasi wajib diisi.'),
  body('kota').notEmpty().withMessage('Kota wajib diisi.'),
  body('tanggal_mulai')
    .notEmpty()
    .custom((v) => !Number.isNaN(Date.parse(v)))
    .withMessage('Tanggal mulai harus berupa tanggal/waktu yang valid.'),
  body('tanggal_selesai')
    .notEmpty()
    .custom((v) => !Number.isNaN(Date.parse(v)))
    .withMessage('Tanggal selesai harus berupa tanggal/waktu yang valid.'),
  body('kuota').isInt({ min: 1 }).withMessage('Kuota harus berupa angka positif.'),
];

// ── Routes ─────────────────────────────────────────────────────
router.get('/',          eventController.getEvents);
router.post('/',         verifyToken, createEventValidation, eventController.createEvent);
router.get('/:id',          eventController.getEventById);
router.delete('/:id',       verifyToken, eventController.deleteEvent);
router.post('/:id/join',    verifyToken, eventController.joinEvent);
router.delete('/:id/join', verifyToken, eventController.leaveEvent);

module.exports = router;
