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
    mapping(string => bytes32) public idToDiploma;
    mapping (string => address) public codeToString;
    mapping(string => bool) public isCodeStudent;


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

    require(bytes(schools[_schoolWallet].name).length == 0, "Truong da ton tai" );    
    require(_schoolWallet != address(0), "thieu dia chi vi");

    // Cập nhật thông tin mapping
    schools[_schoolWallet] = School(_schoolWallet, _name, true);
    schoolAddressList.push(_schoolWallet);
    
    emit SchoolAdded(_schoolWallet, _name);
}

    function updateSchoolStatus(address _schoolWallet, bool _status) public onlyAdmin {
        require(
            bytes(schools[_schoolWallet].name).length > 0,
            "Truong khong ton tai"
        );

        schools[_schoolWallet].isActive = _status;
    }

    // 2. Đăng ký Sinh viên (Dành cho Admin hoặc các Trường)
    // Sinh viên cần tồn tại trên hệ thống trước khi nhận bằng
    function registerStudent(address _studentWallet, string memory _studentCode) public onlyActiveSchool {
        require(!students[_studentWallet].exists, "Sinh vien da ton tai");
         require(!isCodeStudent[_studentCode] , "Ma sinh vien da ton tai");
         require(_studentWallet != address(0), "thieu dia chi vi sinh vien");

        students[_studentWallet] = Student(_studentCode, _studentWallet, true);
        codeToString[_studentCode] = _studentWallet; // Map student code to wallet address]
        isCodeStudent[_studentCode] = true;

        emit StudentRegistered(_studentWallet, _studentCode);
    }

    // 3. Cấp bằng (Dành cho Trường học)
    function issueDiploma(bytes32 _diplomaHash, address _studentWallet , string memory _studentCode) public onlyActiveSchool {
        require(students[_studentWallet].exists, "Sinh vien chua duoc dang ky tren he thong");
        require(diplomas[_diplomaHash].issueDate == 0, "Ma hash bang da ton tai");
        require(idToDiploma[_studentCode] == bytes32(0), "Sinh vien da nhan bang");

        require(codeToString[_studentCode] == _studentWallet, "Ma sinh vien khong khop voi dia chi vi");
    

        idToDiploma[_studentCode] = _diplomaHash;

        diplomas[_diplomaHash] = Diploma({
            diplomaHash: _diplomaHash,
            student: _studentWallet,
            school: msg.sender,
            issueDate: block.timestamp,
            isRevoked: false
        });

        emit DiplomaIssued(_diplomaHash, _studentWallet, msg.sender);
    }


    //tra cuu
    function getDiplomaByStudentId(string memory _studentCode) public view returns (Diploma memory){
        bytes32 hash = idToDiploma[_studentCode];
        require(diplomas[hash].issueDate != 0, "Khong tim thay bang"); // Kiem tra bang co ton tai hay khong);
        return diplomas[hash];
    }

    // 4. Thu hồi bằng (Dành cho Admin hoặc chính Trường đã cấp)
    function revokeDiploma(bytes32 _diplomaHash) public {
        
        Diploma storage dip = diplomas[_diplomaHash];
        require(
            msg.sender == admin || msg.sender == dip.school,
            "Khong co quyen thu hoi"
        );
        require(dip.issueDate != 0, "Bang khong ton tai");
        require(!dip.isRevoked, "Bang da bi thu hoi");

        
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

    function getSchool (address _wallet) public view returns ( School memory ) {
        return schools[_wallet];
    }

     function getStudentl (address _wallet) public view returns ( Student memory ) {
        return students[_wallet];
    }

}