'use strict';

const { pool } = require('../config/db');

/** Cek apakah donor sudah pernah merespon request ini. */
async function findByRequestAndDonor(requestId, donorId) {
  const [[row]] = await pool.query(
    `SELECT * FROM request_responses WHERE request_id = ? AND donor_id = ?`,
    [requestId, donorId]
  );
  return row || null;
}

/** Ambil satu response by id (beserta data request & donor). */
async function findById(id) {
  const [[row]] = await pool.query(
    `SELECT
       rr.*,
       br.requester_id,
       br.golongan_darah AS req_golongan_darah,
       br.status         AS req_status,
       u.nama_lengkap    AS donor_nama,
       u.no_telepon      AS donor_telepon
     FROM request_responses rr
     JOIN blood_requests br ON br.id = rr.request_id
     JOIN users u           ON u.id  = rr.donor_id
     WHERE rr.id = ?`,
    [id]
  );
  return row || null;
}

/** Buat response baru. */
async function create(requestId, donorId, pesan) {
  const [result] = await pool.query(
    `INSERT INTO request_responses (request_id, donor_id, pesan) VALUES (?, ?, ?)`,
    [requestId, donorId, pesan || null]
  );
  return result.insertId;
}

/** Update status response (pemilik permintaan). */
async function updateStatus(id, status) {
  const [result] = await pool.query(
    `UPDATE request_responses SET status = ?, updated_at = NOW() WHERE id = ?`,
    [status, id]
  );
  return result.affectedRows;
}

/** Ambil semua response untuk satu request (beserta data donor). */
async function findByRequestId(requestId) {
  const [rows] = await pool.query(
    `SELECT
       rr.id, rr.request_id, rr.donor_id, rr.pesan, rr.status, rr.created_at,
       u.nama_lengkap AS donor_nama,
       u.no_telepon   AS donor_telepon,
       u.golongan_darah AS donor_golongan_darah,
       u.rhesus       AS donor_rhesus,
       u.kota         AS donor_kota
     FROM request_responses rr
     JOIN users u ON u.id = rr.donor_id
     WHERE rr.request_id = ?
     ORDER BY rr.created_at DESC`,
    [requestId]
  );
  return rows;
}

module.exports = { findByRequestAndDonor, findById, findByRequestId, create, updateStatus };
