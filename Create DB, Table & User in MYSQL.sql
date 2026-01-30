-- Create DB and Tables in MySql
use BookStore;



CREATE DATABASE BookStore; 

-- Create Authors table
CREATE TABLE Authors (
    AuthorID INT PRIMARY KEY auto_increment,
    FirstName VARCHAR(100) NOT NULL,
    LastName VARCHAR(100) NOT NULL,
    BirthDate DATE
);


-- Create Books table
CREATE TABLE Books (
    BookID INT PRIMARY KEY auto_increment,
    Title VARCHAR(255) NOT NULL,
    Publisher VARCHAR(255) NOT NULL,
    ISBN VARCHAR(25) NOT NULL,
    PublishedDate DATE NOT NULL
);



-- Create BookAuthors table
CREATE TABLE BookAuthors (
	BookID INT,
	AuthorID INT,
	FOREIGN KEY (BookID) REFERENCES Books(BookID) ON DELETE CASCADE,
	FOREIGN KEY (AuthorID) REFERENCES Authors(AuthorID) ON DELETE CASCADE
);

-- Create Customers table
CREATE TABLE Customers (
    CustomerID INT PRIMARY KEY auto_increment,
    FirstName VARCHAR(100) NOT NULL,
    LastName VARCHAR(100) NOT NULL,
    Email VARCHAR(255) NOT NULL,
    PhoneNumber VARCHAR(20) NOT NULL,
    Address VARCHAR(255) NOT NULL
);


-- Create Orders table
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY auto_increment,
    CustomerID INT,
    OrderDate DATETIME NOT NULL,
    TotalAmount DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID) ON DELETE CASCADE
);


-- Create OrderDetails table
CREATE TABLE OrderDetails (
    OrderDetailID INT PRIMARY KEY auto_increment,
    OrderID INT,
    BookID INT,
    Quantity INT NOT NULL,
    Price DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID) ON DELETE CASCADE,
    FOREIGN KEY (BookID) REFERENCES Books(BookID) ON DELETE CASCADE
);


-- Create Inventories table
CREATE TABLE Inventories(
   BookID INT PRIMARY KEY,
   Qty INT,
   FOREIGN KEY (BookID) REFERENCES Books(BookID)
);


-- MySQL version: Create user and grant privileges

-- Create user with password
CREATE USER 'nik'@'localhost' IDENTIFIED BY 'abc123';

-- Grant all privileges on BookStore database (equivalent to db_owner role)
GRANT ALL PRIVILEGES ON BookStore.* TO 'nik'@'localhost';

-- Apply the changes
FLUSH PRIVILEGES;

-- Optional: If you want the user to connect from any host (not just localhost)
-- CREATE USER 'nik'@'%' IDENTIFIED BY 'abc123';
-- GRANT ALL PRIVILEGES ON BookStore.* TO 'nik'@'%';
-- FLUSH PRIVILEGES;

