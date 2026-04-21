// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract DiplomaSystem {
    // --- KHAI BÁO DỮ LIỆU ---
    
    address public admin; // Người quản trị tối cao (ví dụ: Bộ Giáo Dục)

    struct School {
        address wallet;
        string name;
        bool isActive;
    }

    struct Student {
        string studentCode;
        address wallet;
        bool exists;
    }

    struct Diploma {
        bytes32 diplomaHash;
        address student;
        address school;
        uint256 issueDate;
        bool isRevoked;
    }

    // Mapping để lưu trữ dữ liệu
    mapping(address => School) public schools;
    mapping(address => Student) public students;
    mapping(bytes32 => Diploma) public diplomas;


    address[] schoolAddressList ;
    

    // Sự kiện để Frontend bắt thông tin
    event SchoolAdded(address indexed schoolWallet, string name);
    event StudentRegistered(address indexed studentWallet, string studentCode);
    event DiplomaIssued(bytes32 indexed diplomaHash, address indexed student, address indexed school);
    event DiplomaRevoked(bytes32 indexed diplomaHash);

    // --- PHÂN QUYỀN (MODIFIERS) ---

    modifier onlyAdmin() {
        require(msg.sender == admin, "Chi Admin moi co quyen");
        _;
    }

    modifier onlyActiveSchool() {
        require(schools[msg.sender].isActive, "Chi truong hoc dang hoat dong moi co quyen");
        _;
    }

    constructor() {
        admin = msg.sender; // Người deploy contract sẽ là Admin
    }

    // --- CÁC HÀM CẦN THIẾT ---

    // 1. Quản lý Trường học (Dành cho Admin)
    function addSchool(address _schoolWallet, string memory _name) public onlyAdmin {
    // Kiểm tra xem trường đã tồn tại trong danh sách chưa (để tránh push trùng)
    // Nếu wallet này chưa từng được lưu (name rỗng), thì mới push vào mảng
    if (bytes(schools[_schoolWallet].name).length == 0) {
        schoolAddressList.push(_schoolWallet);
    }

    // Cập nhật thông tin mapping
    schools[_schoolWallet] = School(_schoolWallet, _name, true);
    
    emit SchoolAdded(_schoolWallet, _name);
}

    function updateSchoolStatus(address _schoolWallet, bool _status) public onlyAdmin {
        schools[_schoolWallet].isActive = _status;
    }

    // 2. Đăng ký Sinh viên (Dành cho Admin hoặc các Trường)
    // Sinh viên cần tồn tại trên hệ thống trước khi nhận bằng
    function registerStudent(address _studentWallet, string memory _studentCode) public onlyActiveSchool {
        require(!students[_studentWallet].exists, "Sinh vien da ton tai");
        students[_studentWallet] = Student(_studentCode, _studentWallet, true);
        emit StudentRegistered(_studentWallet, _studentCode);
    }

    // 3. Cấp bằng (Dành cho Trường học)
    function issueDiploma(bytes32 _diplomaHash, address _studentWallet) public onlyActiveSchool {
        require(students[_studentWallet].exists, "Sinh vien chua duoc dang ky tren he thong");
        require(diplomas[_diplomaHash].issueDate == 0, "Ma hash bang da ton tai");

        diplomas[_diplomaHash] = Diploma({
            diplomaHash: _diplomaHash,
            student: _studentWallet,
            school: msg.sender,
            issueDate: block.timestamp,
            isRevoked: false
        });

        emit DiplomaIssued(_diplomaHash, _studentWallet, msg.sender);
    }

    // 4. Thu hồi bằng (Dành cho Admin hoặc chính Trường đã cấp)
    function revokeDiploma(bytes32 _diplomaHash) public {
        Diploma storage dip = diplomas[_diplomaHash];
        require(
            msg.sender == admin || msg.sender == dip.school,
            "Khong co quyen thu hoi"
        );
        require(dip.issueDate != 0, "Bang khong ton tai");
        
        dip.isRevoked = true;
        emit DiplomaRevoked(_diplomaHash);
    }

    // 5. Kiểm tra bằng (Public - Ai cũng có thể gọi, không tốn Gas)
    function verifyDiploma(bytes32 _diplomaHash) public view returns (
        bool isValid,
        string memory studentCode,
        string memory schoolName,
        uint256 date
    ) {
        Diploma memory dip = diplomas[_diplomaHash];
        
        // Điều kiện bằng hợp lệ: Đã cấp (date > 0) và chưa bị thu hồi
        if (dip.issueDate == 0 || dip.isRevoked) {
            return (false, "", "", 0);
        }

        return (
            true,
            students[dip.student].studentCode,
            schools[dip.school].name,
            dip.issueDate
        );
    }

    // Get the list of school addresses
    function getSchoolAddressList ( ) public view returns (address[] memory) {
       
        return schoolAddressList;
    
    }
}