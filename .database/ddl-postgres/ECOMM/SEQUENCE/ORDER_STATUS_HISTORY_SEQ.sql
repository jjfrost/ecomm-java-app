CREATE SEQUENCE "ecomm"."order_status_history_seq"
    AS bigint
    INCREMENT BY 1
    MINVALUE 1
    MAXVALUE 9223372036854775807
    START WITH 1
    CACHE 20
    NO CYCLE;
