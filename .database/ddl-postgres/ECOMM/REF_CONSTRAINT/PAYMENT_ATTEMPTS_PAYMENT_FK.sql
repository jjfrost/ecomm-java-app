ALTER TABLE "ecomm"."payment_attempts"
    ADD CONSTRAINT "payment_attempts_payment_fk" FOREIGN KEY (payment_id) REFERENCES ecomm.payments(payment_id);
