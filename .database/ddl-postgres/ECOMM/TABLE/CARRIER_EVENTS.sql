CREATE TABLE "ecomm"."carrier_events" (
    "carrier_event_id" bigint NOT NULL,
    "shipment_id" bigint NOT NULL,
    "event_code" character varying(40) NOT NULL,
    "event_description" character varying(500) NOT NULL,
    "event_location" character varying(200),
    "event_time" timestamp with time zone NOT NULL,
    "received_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."carrier_events"
    ADD CONSTRAINT "carrier_events_code_check" CHECK (((event_code)::text = ANY ((ARRAY['LABEL_CREATED'::character varying, 'PICKED_UP'::character varying, 'IN_TRANSIT'::character varying, 'OUT_FOR_DELIVERY'::character varying, 'DELIVERED'::character varying, 'DELIVERY_EXCEPTION'::character varying, 'RETURNED_TO_SENDER'::character varying])::text[])));

ALTER TABLE "ecomm"."carrier_events"
    ADD CONSTRAINT "carrier_events_pkey" PRIMARY KEY (carrier_event_id);
