# The session and the settings are each one JSON document in a `documents` table, replaced whole on save

They are small, always read and written whole, and their shape will grow; a JSON document gains a field without a migration.
Rejected: tables for windows and tabs (a session is never queried, only saved and loaded).
