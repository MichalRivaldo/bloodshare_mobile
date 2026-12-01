'use strict';

/**
 * Middleware: pastikan user yang terautentikasi memiliki role 'admin'.
 * Harus dipasang SETELAH verifyToken.
 */
function isAdmin(req, res, next) {
  if (!req.user || req.user.role !== 'admin') {
    return res.status(403).json({
      success: false,
      message: 'Akses ditolak. Hanya admin yang diizinkan.',
      data: null,
    });
  }
  return next();
}

module.exports = isAdmin;
