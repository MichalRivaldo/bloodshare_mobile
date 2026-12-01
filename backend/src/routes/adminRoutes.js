'use strict';

const { Router } = require('express');
const { body }   = require('express-validator');
const verifyToken = require('../middleware/verifyToken');
const isAdmin     = require('../middleware/isAdmin');
const {
  getAllUsers,
  toggleUserStatus,
  getAllRequests,
  deleteRequest,
  deleteEvent,
} = require('../controllers/adminController');

const router = Router();

// Semua endpoint admin wajib login + role admin
router.use(verifyToken, isAdmin);

// GET /api/admin/users
router.get('/users', getAllUsers);

// PATCH /api/admin/users/:id/status
router.patch('/users/:id/status', [
  body('is_active').isBoolean().withMessage('is_active harus berupa boolean (true/false).'),
], toggleUserStatus);

// GET /api/admin/requests
router.get('/requests', getAllRequests);

// DELETE /api/admin/requests/:id
router.delete('/requests/:id', deleteRequest);

// DELETE /api/admin/events/:id
router.delete('/events/:id', deleteEvent);

module.exports = router;
