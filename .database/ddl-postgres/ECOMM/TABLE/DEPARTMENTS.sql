CREATE TABLE "ecomm"."departments" (
    "department_id" bigint NOT NULL,
    "department_name" character varying(100) NOT NULL,
    "manager_id" bigint,
    "location_id" bigint
) USING heap;

ALTER TABLE "ecomm"."departments"
    ADD CONSTRAINT "departments_pkey" PRIMARY KEY (department_id);

ALTER TABLE "ecomm"."departments"
    ADD CONSTRAINT "departments_name_key" UNIQUE (department_name);
