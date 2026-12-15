CREATE TABLE "ecomm"."return_requests" (
    "return_request_id" bigint NOT NULL,
    "order_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "return_reason" character varying(40) NOT NULL,
    "return_status" character varying(30) NOT NULL,
    "authorization_code" character varying(100),
    "customer_notes" character varying(2000),
    "requested_at" timestamp with time zone NOT NULL,
    "authorized_at" timestamp with time zone,
    "received_at" timestamp with time zone,
    "completed_at" timestamp with time zone
) USING heap;

ALTER TABLE "ecomm"."return_requests"
    ADD CONSTRAINT "return_requests_reason_check" CHECK (((return_reason)::text = ANY ((ARRAY['DAMAGED'::character varying, 'DEFECTIVE'::character varying, 'WRONG_ITEM'::character varying, 'NOT_AS_DESCRIBED'::character varying, 'NO_LONGER_NEEDED'::character varying, 'OTHER'::character varying])::text[])));

ALTER TABLE "ecomm"."return_requests"
    ADD CONSTRAINT "return_requests_status_check" CHECK (((return_status)::text = ANY ((ARRAY['REQUESTED'::character varying, 'AUTHORIZED'::character varying, 'IN_TRANSIT'::character varying, 'RECEIVED'::character varying, 'INSPECTED'::character varying, 'COMPLETED'::character varying, 'REJECTED'::character varying, 'CANCELLED'::character varying])::text[])));

ALTER TABLE "ecomm"."return_requests"
    ADD CONSTRAINT "return_requests_pkey" PRIMARY KEY (return_request_id);

ALTER TABLE "ecomm"."return_requests"
    ADD CONSTRAINT "return_requests_authorization_key" UNIQUE (authorization_code);
