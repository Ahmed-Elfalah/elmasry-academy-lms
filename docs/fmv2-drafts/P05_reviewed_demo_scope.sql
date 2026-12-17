-- Reviewed production demo row identity set, generated read-only 2026-12-17.
-- No raw UUIDs or row data included. Requires caller to hold release table locks.
DO $scope$
BEGIN
 IF (SELECT encode(sha256(convert_to(coalesce(string_agg(payment_id::text,',' ORDER BY payment_id),''),'UTF8')),'hex') FROM public.payments) IS DISTINCT FROM '6f56a82075d09fbbfec63badbbe5c78c37ef398ce5c9635a8f1504d533e8e7e5'
 OR (SELECT encode(sha256(convert_to(coalesce(string_agg(expense_id::text,',' ORDER BY expense_id),''),'UTF8')),'hex') FROM public.expenses) IS DISTINCT FROM '8768dd549bc53a7865439b9faa8ad461da3c72db5a46f297176b0ce520194f43'
 OR (SELECT encode(sha256(convert_to(coalesce(string_agg(transfer_id::text,',' ORDER BY transfer_id),''),'UTF8')),'hex') FROM public.cash_box_transfers) IS DISTINCT FROM '3b6a08b2216b6d940ea9ae59db294b29851b00d9c6547dd7f0947f8b7294cacd'
 OR (SELECT encode(sha256(convert_to(coalesce(string_agg(cash_box_id::text,',' ORDER BY cash_box_id),''),'UTF8')),'hex') FROM public.cash_boxes) IS DISTINCT FROM 'd994ea03f79d8d8ca4bdbe85b8c9d63bc4cb1d61984c69fcdeb2e8b652f4589e'
 THEN RAISE EXCEPTION 'Demo row identity set changed; stop and review'; END IF;
END;
$scope$;
