PRAGMA foreign_keys=ON;
.headers on
.mode box
.print COMMIT: before
SELECT vehicle_id,current_mileage FROM vehicle WHERE vehicle_id IN (1,2);
BEGIN;
UPDATE vehicle SET current_mileage=current_mileage+10 WHERE vehicle_id=1;
UPDATE vehicle SET current_mileage=current_mileage+20 WHERE vehicle_id=2;
COMMIT;
.print COMMIT: after
SELECT vehicle_id,current_mileage FROM vehicle WHERE vehicle_id IN (1,2);
.print ROLLBACK: inside
BEGIN;
UPDATE vehicle SET current_mileage=current_mileage+1000 WHERE vehicle_id=1;
UPDATE vehicle SET current_mileage=current_mileage+2000 WHERE vehicle_id=2;
SELECT vehicle_id,current_mileage FROM vehicle WHERE vehicle_id IN (1,2);
ROLLBACK;
.print ROLLBACK: after
SELECT vehicle_id,current_mileage FROM vehicle WHERE vehicle_id IN (1,2);
.print SAVEPOINT: inside
BEGIN;
UPDATE vehicle SET current_mileage=current_mileage+5 WHERE vehicle_id=1;
SAVEPOINT stage_two;
UPDATE vehicle SET current_mileage=current_mileage+50 WHERE vehicle_id=2;
SELECT vehicle_id,current_mileage FROM vehicle WHERE vehicle_id IN (1,2);
ROLLBACK TO stage_two;
RELEASE stage_two;
COMMIT;
.print SAVEPOINT: after commit
SELECT vehicle_id,current_mileage FROM vehicle WHERE vehicle_id IN (1,2);
