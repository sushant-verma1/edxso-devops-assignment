GRANT CREATE ON SCHEMA app TO edxso_auth_owner;
SET ROLE edxso_auth_owner;
CREATE FUNCTION app.session_refresh_csrf(p_token text,p_csrf text) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
BEGIN
 UPDATE app.sessions SET csrf_hash=p_csrf WHERE token_hash=p_token AND revoked_at IS NULL AND expires_at>clock_timestamp();
 RETURN FOUND;
END $$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_auth_owner;
REVOKE ALL ON FUNCTION app.session_refresh_csrf(text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.session_refresh_csrf(text,text) TO edxso_api;
