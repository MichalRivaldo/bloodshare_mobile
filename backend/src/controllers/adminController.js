'use strict';

const { validationResult } = require('express-validator');
const { pool } = require('../config/db');
const { sendSuccess, sendError } = require('../utils/response');

// ─── GET /api/admin/users ────────────────────────────────────────────────────
async function getAllUsers(req, res, next) {
  try {
    const [rows] = await pool.query(
      `SELECT id, nama_lengkap, email, no_telepon, golongan_darah, rhesus, kota,
              is_donor_aktif, total_donasi, is_verified, is_active, role, created_at
       FROM users
       ORDER BY created_at DESC`
    );

    return sendSuccess(res, {
      message: 'Daftar semua pengguna.',
      data: { users: rows },
    });
  } catch (err) {
    next(err);
  }
}

// ─── PATCH /api/admin/users/:id/status ───────────────────────────────────────
async function toggleUserStatus(req, res, next) {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(422).json({
        success: false,
        message: 'Validasi gagal.',
        data: errors.array(),
      });
    }

    const targetId = Number(req.params.id);
    if (targetId === req.user.id) {
      return sendError(res, {
        statusCode: 400,
        message: 'Admin tidak dapat memblokir akunnya sendiri.',
      });
    }

    const isActive = req.body.is_active ? 1 : 0;
    const [result] = await pool.query(
      `UPDATE users SET is_active = ?, updated_at = NOW() WHERE id = ?`,
      [isActive, targetId]
    );

    if (!result.affectedRows) {
      return sendError(res, { statusCode: 404, message: 'User tidak ditemukan.' });
    }

    return sendSuccess(res, {
      message: isActive ? 'Akun user berhasil diaktifkan.' : 'Akun user berhasil diblokir.',
      data: { id: targetId, is_active: isActive },
    });
  } catch (err) {
    next(err);
  }
}

// ─── GET /api/admin/requests ─────────────────────────────────────────────────
async function getAllRequests(req, res, next) {
  try {
    const [rows] = await pool.query(
      `SELECT br.*, u.nama_lengkap AS requester_nama, u.email AS requester_email
       FROM blood_requests br
       JOIN users u ON u.id = br.requester_id
       ORDER BY br.created_at DESC`
    );

    return sendSuccess(res, {
      message: 'Daftar semua permintaan darah.',
      data: { requests: rows },
    });
  } catch (err) {
    next(err);
  }
}

// ─── DELETE /api/admin/requests/:id ──────────────────────────────────────────
async function deleteRequest(req, res, next) {
  try {
    const [result] = await pool.query(
      `DELETE FROM blood_requests WHERE id = ?`,
      [Number(req.params.id)]
    );

    if (!result.affectedRows) {
      return sendError(res, { statusCode: 404, message: 'Permintaan tidak ditemukan.' });
    }

    return sendSuccess(res, {
      message: 'Permintaan darah berhasil dihapus oleh admin.',
      data: null,
    });
  } catch (err) {
    next(err);
  }
}

// ─── DELETE /api/admin/events/:id ────────────────────────────────────────────
async function deleteEvent(req, res, next) {
  try {
    const [result] = await pool.query(
      `DELETE FROM donor_events WHERE id = ?`,
      [Number(req.params.id)]
    );

    if (!result.affectedRows) {
      return sendError(res, { statusCode: 404, message: 'Event tidak ditemukan.' });
    }

    return sendSuccess(res, {
      message: 'Event donor berhasil dihapus oleh admin.',
      data: null,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  getAllUsers,
  toggleUserStatus,
  getAllRequests,
  deleteRequest,
  deleteEvent,
};
