
## Overview

Attenda is a decentralized attendance tracking system built on the Stacks blockchain using Clarity smart contracts. The system provides immutable, transparent, and secure tracking of student attendance records for educational institutions.

## System Architecture

The Attenda system consists of two main smart contracts:

### 1. Attendance Tracker Contract (`attendance-tracker.clar`)
- Core attendance functionality
- Student registration and management
- Daily attendance recording
- Attendance status queries
- Statistics and reporting

### 2. School Management Contract (`school-management.clar`)
- School administrator management
- Class and course management
- Teacher assignment and permissions
- Academic period management

## Key Features

### Immutable Records
- All attendance records are permanently stored on the blockchain
- Historical data cannot be tampered with or deleted
- Provides auditable trail for academic compliance

### Role-Based Access Control
- School administrators can register students and teachers
- Teachers can mark attendance for their assigned classes
- Students can view their own attendance records
- Public access to aggregate statistics (privacy-preserving)

### Automated Statistics
- Real-time calculation of attendance percentages
- Class-wide attendance summaries
- Individual student attendance tracking
- Automated alerts for low attendance

## Smart Contract Functions

### Attendance Tracker
- `register-student`: Add new students to the system
- `mark-attendance`: Record daily attendance (present/absent/late)
- `get-attendance-record`: Retrieve specific attendance records
- `get-student-stats`: Calculate attendance statistics
- `get-class-attendance`: View class-wide attendance for specific dates

### School Management
- `register-school-admin`: Initialize school administrator
- `add-teacher`: Register teaching staff
- `create-class`: Set up class structures
- `assign-teacher-to-class`: Link teachers with their classes
- `set-academic-period`: Define school calendar periods

## Data Structures

### Student Record
```clarity
{
  student-id: uint,
  name: (string-ascii 50),
  class-id: uint,
  enrollment-date: uint,
  is-active: bool
}
```

### Attendance Record
```clarity
{
  student-id: uint,
  class-id: uint,
  date: uint,
  status: (string-ascii 10), ;; "present", "absent", "late"
  recorded-by: principal,
  timestamp: uint
}
```

### Class Information
```clarity
{
  class-id: uint,
  class-name: (string-ascii 50),
  teacher-id: principal,
  max-students: uint,
  is-active: bool
}
```

## Usage Examples

### For School Administrators
1. Initialize the system with school admin privileges
2. Register students and teachers
3. Create class structures
4. Assign teachers to classes
5. Monitor system-wide attendance statistics

### For Teachers
1. View assigned classes
2. Take daily attendance
3. Generate attendance reports
4. Monitor individual student patterns

### For Students/Parents
1. View personal attendance records
2. Check attendance statistics
3. Access historical attendance data

## Benefits

### Transparency
- All stakeholders can verify attendance records
- Public statistics promote accountability
- No single point of failure or manipulation

### Efficiency
- Automated calculations reduce manual work
- Real-time updates and notifications
- Streamlined reporting processes

### Compliance
- Immutable records satisfy regulatory requirements
- Audit-friendly data structure
- Standardized reporting formats

### Security
- Blockchain-based security model
- Role-based access controls
- Cryptographic proof of records

## Technical Specifications

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Data Storage**: On-chain (immutable)
- **Access Control**: Principal-based authentication
- **Error Handling**: Comprehensive error codes and messages

## Getting Started

### Prerequisites
- Clarinet CLI tool
- Basic understanding of Clarity language
- Stacks wallet for deployment

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd attenda

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

### Configuration
1. Update `Clarinet.toml` with your deployment settings
2. Configure network settings in `settings/` directory
3. Set up initial admin principals in deployment scripts

## Testing

The project includes comprehensive tests covering:
- Student registration workflows
- Attendance marking scenarios
- Permission and access control
- Error handling and edge cases
- Statistical calculations

## Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement your changes with tests
4. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For technical support or questions:
- Create an issue in the repository
- Contact the development team
- Check documentation and examples

## Roadmap

### Phase 1 (Current)
- ✅ Basic attendance tracking
- ✅ Student and teacher management
- ✅ Role-based permissions

### Phase 2 (Planned)
- 🔄 Integration with existing school systems
- 🔄 Mobile application interface
- 🔄 Advanced analytics and insights

### Phase 3 (Future)
- 📋 Multi-school support
- 📋 Parent/guardian notifications
- 📋 Integration with academic systems

---

**Attenda** - Making school attendance tracking transparent, secure, and efficient through blockchain technology.
