-- Create a new user who has all permissions on bookstore db

CREATE LOGIN nik WITH PASSWORD = 'abc123';
go

use BookStore ;
go

CREATE USER nik FOR LOGIN nik;
go

ALTER ROLE db_owner ADD MEMBER nik;
go








