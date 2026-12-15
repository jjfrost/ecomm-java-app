-- Column ownership is restored by install.sql after tables exist.
CREATE SEQUENCE "ecomm"."return_request_seq"
    AS bigint
    INCREMENT BY 1
    MINVALUE 1
    MAXVALUE 9223372036854775807
    START WITH 43021
    CACHE 1
    NO CYCLE;
