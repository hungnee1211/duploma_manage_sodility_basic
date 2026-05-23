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
        string studentName; // Đã bổ sung lưu tên sinh viên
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

    address[] schoolAddressList;
    
    // Sự kiện để Frontend bắt thông tin
    event SchoolAdded(address indexed schoolWallet, string name);
    event StudentRegistered(address indexed studentWallet, string studentCode, string studentName); 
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
        require(bytes(schools[_schoolWallet].name).length == 0, "Truong da ton tai");    
        require(_schoolWallet != address(0), "thieu dia chi vi");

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

    // 2. Đăng ký Sinh viên (Bảo mật: Chặn trùng ví, trùng mã và kiểm tra vai trò ví)
    function registerStudent(address _studentWallet, string memory _studentCode, string memory _studentName) public onlyActiveSchool {
        // Kiểm tra ví nhận không được là ví trường học hoặc admin
        require(bytes(schools[_studentWallet].name).length == 0, "Vi nay thuoc ve mot truong hoc, khong the dang ky sinh vien");
        require(_studentWallet != admin, "Vi nay la cua Admin, khong the dang ky sinh vien");

        // [KIỂM TRA ĐÃ ĐĂNG KÝ]: Chặn trùng lặp thông tin
        require(!students[_studentWallet].exists, "Dia chi vi sinh vien nay da duoc dang ky tren he thong");
        require(!isCodeStudent[_studentCode], "Ma sinh vien nay da duoc dang ky tren he thong"); 
        
        // [KIỂM TRA ĐÃ CÓ BẰNG CHƯA]: Chặn trường hợp hy hữu mã này đã có bằng gắn với ví khác
        require(idToDiploma[_studentCode] == bytes32(0), "Ma sinh vien nay da tung duoc cap bang");

        require(_studentWallet != address(0), "thieu dia chi vi sinh vien");

        students[_studentWallet] = Student(_studentCode, _studentName, _studentWallet, true);
        codeToString[_studentCode] = _studentWallet; 
        isCodeStudent[_studentCode] = true;

        emit StudentRegistered(_studentWallet, _studentCode, _studentName);
    }

    // 3. Cấp bằng (Bảo mật: Chặn trùng bằng, xác thực khớp thông tin đăng ký)
    function issueDiploma(bytes32 _diplomaHash, address _studentWallet, string memory _studentCode) public onlyActiveSchool {
        // [KIỂM TRA ĐĂNG KÝ]: Bắt buộc sinh viên phải tồn tại và đúng thông tin đồng bộ trước đó
        require(isCodeStudent[_studentCode], "Ma sinh vien nay chua duoc dang ky"); 
        require(students[_studentWallet].exists, "Vi sinh vien nay chua duoc dang ky tren he thong");
        require(codeToString[_studentCode] == _studentWallet, "Ma sinh vien va dia chi vi khong khop voi du lieu da dang ky");
    
        // [KIỂM TRA ĐÃ CÓ BẰNG]: Chặn tuyệt đối việc cấp bằng lần thứ 2 cho cùng một sinh viên
        require(idToDiploma[_studentCode] == bytes32(0), "Sinh vien co ma nay da duoc cap bang roi"); 
        require(diplomas[_diplomaHash].issueDate == 0, "Ma hash bang nay da ton tai tren mang luoi");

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

    // Tra cứu
    function getDiplomaByStudentId(string memory _studentCode) public view returns (Diploma memory){
        bytes32 hash = idToDiploma[_studentCode];
        require(diplomas[hash].issueDate != 0, "Khong tim thay bang cua ma sinh vien nay"); 
        return diplomas[hash];
    }

    // 4. Thu hồi bằng
    function revokeDiploma(bytes32 _diplomaHash) public {
        Diploma storage dip = diplomas[_diplomaHash];
        require(
            msg.sender == admin || msg.sender == dip.school,
            "Khong co quyen thu hoi"
        );
        require(dip.issueDate != 0, "Bang khong ton tai");
        require(!dip.isRevoked, "Bang da bi thu hoi tu truoc");
        
        dip.isRevoked = true;
        emit DiplomaRevoked(_diplomaHash);
    }

    // 5. Kiểm tra bằng công khai
    function verifyDiploma(bytes32 _diplomaHash) public view returns (
        bool isValid,
        string memory studentCode,
        string memory studentName, 
        string memory schoolName,  
        uint256 date               
    ) {
        Diploma memory dip = diplomas[_diplomaHash];
        
        if (dip.issueDate == 0 || dip.isRevoked) {
            return (false, "", "", "", 0);
        }

        return (
            true,
            students[dip.student].studentCode,
            students[dip.student].studentName, 
            schools[dip.school].name,
            dip.issueDate
        );
    }

    // Các hàm getter
    function getSchoolAddressList() public view returns (address[] memory) {
        return schoolAddressList;
    }

    function getSchool(address _wallet) public view returns (School memory) {
        return schools[_wallet];
    }

    function getStudentl(address _wallet) public view returns (Student memory) {
        return students[_wallet];
    }
}