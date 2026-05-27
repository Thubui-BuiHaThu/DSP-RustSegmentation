function plotDSPAnalysis(imgColor, imgGray)
    % ÉP KIỂU ĐỒNG BỘ ĐỂ KHÔNG BỊ LỖI PHÉP TOÁN MIỀN TẦN SỐ
    imgGray = double(imgGray); 
    [M, N] = size(imgGray);
    
    %% --------------------------------------------------------------------
    %% PHẦN 1: TÍNH TOÁN ĐÁP ỨNG TOÁN HỌC THEO ĐÚNG THÔNG SỐ CODE CHÍNH
    %% --------------------------------------------------------------------
    N_fft = 128; 
    omega_axis = linspace(-pi, pi, N_fft);
    [U, V] = meshgrid(omega_axis, omega_axis);
    
    % 1. Đáp ứng Bộ lọc thông cao Cân bằng sáng (Trừ nền trung bình kích thước 31x31)
    h_avg = fspecial('average', 31);
    % Biến đổi Fourier của mặt nạ trung bình h_avg sang miền [-pi, pi]
    H_low = fftshift(fft2(h_avg, N_fft, N_fft));
    H_spatial_HP = 1 - abs(H_low); % Phép trừ nền tương đương bộ lọc thông cao
    
    % 2. Đáp ứng Bộ lọc Bilateral (Mô phỏng thành phần Gaussian không gian với SpatialSigma = 2)
    % Chuẩn hóa SpatialSigma = 2 sang miền tần số góc tương đương
    sigma_spatial = 2 / 7; 
    H_bilat_spatial = exp(-(U.^2 + V.^2) / (2 * sigma_spatial^2));
    
    % 3. Đáp ứng Bộ lọc Tần số cục bộ (Dựa trên ma trận khoảng cách R chuẩn của ô trượt)
    % Không dùng mat2gray hay bão hòa, giữ nguyên dải thông tuyến tính liên tục từ tâm ra góc
    R_mesh = sqrt(U.^2 + V.^2); 
    max_distance_corner = pi * sqrt(2); % Khoảng cách lớn nhất tại góc phổ
    H_freq_HP = R_mesh / max_distance_corner; % Giữ trọn vẹn đặc tính dốc dải thông

    %% --------------------------------------------------------------------
    %% PHẦN 2: TÍNH TOÁN CÁC TRẠNG THÁI TÍN HIỆU THỰC NGHIỆM ĐỒNG BỘ
    %% --------------------------------------------------------------------
    % Bước 1: Cân bằng sáng bằng trừ khối trung bình 31x31
    bgIllumination = imfilter(imgGray, h_avg, 'replicate');
    imgCorrected = imgGray - bgIllumination;
    imgCorrectedNorm = (imgCorrected - min(imgCorrected(:))) / (max(imgCorrected(:)) - min(imgCorrected(:)));
    
    % Bước 2: Lọc Bilateral với thông số y hệt code chính
    imgBilateral = imbilatfilt(uint8(255 * imgCorrectedNorm), 'DegreeOfSmoothing', 0.02, 'SpatialSigma', 2);
    
    % Bước 3: Trích xuất tần số cục bộ bằng toán tử không gian tương đương tối ưu (Kích thước cửa sổ = 7)
    localStd = stdfilt(double(imgBilateral), true(7));
    [Gmag, ~] = imgradient(double(imgBilateral), 'sobel');
    freqMap = mat2gray(localStd .* Gmag);
    
    % Bước 4: Mạng lọc màu HSV cho rỉ sét
    imgHSV = rgb2hsv(imgColor);
    H_channel = imgHSV(:,:,1);
    S_channel = imgHSV(:,:,2);
    V_channel = imgHSV(:,:,3);
    rustColorMask = (H_channel >= 0.0 & H_channel <= 0.15) & (S_channel >= 0.15) & (V_channel >= 0.15);

    %% --------------------------------------------------------------------
    %% FIGURE 1: ĐÁP ỨNG TOÁN HỌC 3D VÀ HÌNH CHIẾU CẮT NGANG CHUẨN XÁC
    %% --------------------------------------------------------------------
    figure('Name', 'Figure 1: Dap ung toan hoc mien tan so tu -pi den pi', 'NumberTitle', 'off');
    colormap('jet');
    mid_idx = floor(N_fft / 2) + 1; 
    
    % --- Cột 1: Bộ lọc thông cao Cân bằng sáng (31x31) ---
    subplot(2, 4, 1); mesh(U, V, H_spatial_HP); shading interp;
    title('3D HPF Cân Bằng Sáng'); xlabel('\omega_u'); ylabel('\omega_v'); zlabel('|H|'); grid on; view(-37.5, 30);
    xlim([-pi pi]); ylim([-pi pi]); zlim([0 1.05]);
    
    subplot(2, 4, 5); plot(omega_axis, H_spatial_HP(mid_idx, :), 'LineWidth', 2, 'Color', 'r');
    grid on; title('Cắt ngang Cân Bằng Sáng'); xlabel('\omega_u (rad)'); ylabel('|H(\omega)|'); 
    xlim([-pi pi]); ylim([-0.05 1.05]);

    % --- Cột 2: Bộ lọc Bilateral (SpatialSigma = 2) ---
    subplot(2, 4, 2); mesh(U, V, H_bilat_spatial); shading interp;
    title('3D Lọc Bilateral'); xlabel('\omega_u'); ylabel('\omega_v'); zlabel('|H|'); grid on; view(-37.5, 30);
    xlim([-pi pi]); ylim([-pi pi]); zlim([0 1.05]);
    
    subplot(2, 4, 6); plot(omega_axis, H_bilat_spatial(mid_idx, :), 'LineWidth', 2, 'Color', 'm');
    grid on; title('Cắt ngang Bilateral'); xlabel('\omega_u (rad)'); ylabel('|H(\omega)|'); 
    xlim([-pi pi]); ylim([-0.05 1.05]);

    % --- Cột 3: Bộ lọc Thông cao Tần số cục bộ (Cửa sổ = 7) ---
    subplot(2, 4, 3); mesh(U, V, H_freq_HP); shading interp;
    title('3D Lọc Tần Số Cục Bộ'); xlabel('\omega_u'); ylabel('\omega_v'); zlabel('|H|'); grid on; view(-37.5, 30);
    xlim([-pi pi]); ylim([-pi pi]); zlim([0 1.05]);
    
    subplot(2, 4, 7); plot(omega_axis, H_freq_HP(mid_idx, :), 'LineWidth', 2, 'Color', 'b');
    grid on; title('Cắt ngang Lọc Tần Số'); xlabel('\omega_u (rad)'); ylabel('|H(\omega)|'); 
    xlim([-pi pi]); ylim([-0.05 1.05]); % Đồ thị dốc chữ V chuẩn xác, cắt biên tại đúng vị trí 1/sqrt(2)

    % --- Cột 4: Bộ lọc Thông dải màu HSV ---
    subplot(2, 4, 4);
    [H_grid, S_grid] = meshgrid(linspace(0,1,100), linspace(0,1,100));
    HSV_Passband = (H_grid >= 0.0 & H_grid <= 0.15) & (S_grid >= 0.15);
    mesh(H_grid, S_grid, double(HSV_Passband)); shading interp;
    title('3D Bộ Lọc Màu HSV'); xlabel('Hue'); ylabel('Sat'); zlabel('Pass'); grid on; view(-20, 45);
    
    subplot(2, 4, 8); h_axis = linspace(0, 1, 100);
    plot(h_axis, double(HSV_Passband(50, :)), 'LineWidth', 2, 'Color', [0 0.5 0]);
    grid on; title('Cắt ngang dải thông Hue'); xlabel('Hue'); ylabel('Hệ số'); ylim([-0.05 1.05]);

    %% --------------------------------------------------------------------
    %% FIGURE 2: DÒNG CHẢY TÍN HIỆU ẢNH THỰC NGHIỆM THEO ĐÚNG TIẾN TRÌNH
    %% --------------------------------------------------------------------
    figure('Name', 'Figure 2: Dong chay tin hieu anh thuc nghiem theo dung thu tu xu ly', 'NumberTitle', 'off');
    
    subplot(2, 3, 1); imshow(imgColor); title('1. Tín hiệu Ảnh gốc ban đầu');
    subplot(2, 3, 2); imshow(imgCorrectedNorm, []); title('2. Tín hiệu sau Cân bằng sáng'); colorbar;
    subplot(2, 3, 3); imshow(imgBilateral, []); title('3. Tín hiệu sau Lọc Bilateral'); colorbar;
    subplot(2, 3, 4); imshow(freqMap, []); title('4. Tín hiệu sau Lọc Tần số cục bộ'); colorbar;
    subplot(2, 3, 5); imshow(rustColorMask); title('5. Mặt nạ sau Bộ lọc Màu HSV');
    
    drawnow; 

end