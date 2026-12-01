-- Fictional demonstration data only. Import after schema.sql.
-- All slots start as "available"; reservations are made through the app.

INSERT INTO organizations (org_name, acronym, adviser) VALUES
('Junior Philippine Computer Society', 'JPCS', 'Demo Adviser A'),
('Supreme Student Council',            'SSC',  'Demo Adviser B'),
('Arts and Culture Society',           'ACS',  'Demo Adviser C');

INSERT INTO activities (title, description, venue, activity_date, start_time, end_time, status) VALUES
('Gymnasium Morning Slot',   'Open slot for organization events', 'Gymnasium',      '2027-01-15', '08:00:00', '12:00:00', 'available'),
('AVR Afternoon Slot',       'Audio-visual room booking',         'AVR 1',          '2027-01-16', '13:00:00', '17:00:00', 'available'),
('Computer Lab Workshop',    'Hands-on workshop slot',            'Computer Lab 3', '2027-01-18', '09:00:00', '16:00:00', 'available'),
('Function Hall Whole Day',  'Seminars and assemblies',           'Function Hall',  '2027-01-20', '08:00:00', '17:00:00', 'available'),
('Library Lobby Exhibit',    'Exhibit and booth space',           'Library Lobby',  '2027-01-22', '10:00:00', '15:00:00', 'available');
