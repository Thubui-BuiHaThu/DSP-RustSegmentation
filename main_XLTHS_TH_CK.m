% =========================================================================
% BƯỚC 1: ĐỌC ẢNH VÀ TIỀN XỬ LÝ (TÍCH HỢP CÂN BẰNG SÁNG)
% =========================================================================
imgColor = imread('metal_corrosion.jpg');
imgGray = rgb2gray(imgColor);
% --- THUẬT TOÁN CÂN BẰNG SÁNG ---
% Sử dụng bộ lọc với kích thước cửa sổ lớn (ví dụ: 31x31) để tìm xu hướng sáng của nền
bgIllumination = imfilter(double(imgGray), fspecial('average', 31), 'replicate');
% Trừ đi ảnh nền để triệt tiêu hiện tượng lóa sáng/bóng đổ không đều
imgCorrected = double(imgGray) - bgIllumination;
% Chuẩn hóa dải giá trị ảnh về lại dải [0, 255] chuẩn của ảnh xám
imgCorrected = uint8(255 * (imgCorrected - min(imgCorrected(:))) / (max(imgCorrected(:)) - min(imgCorrected(:))));
% Khử nhiễu bề mặt trên ảnh đã cân bằng sáng, giữ lại nguyên vẹn tần số cao của cấu trúc mòn
img = imbilatfilt(imgCorrected, 'DegreeOfSmoothing', 0.02, 'SpatialSigma', 2);
if size(img, 3) == 3
    imgGray = rgb2gray(img); 
else
    imgGray = img;
end
% =========================================================================
% BƯỚC 2 & 3: TÍNH TẦN SỐ VÀ KHỬ CẠNH CƠ KHÍ BẰNG HSV
% =========================================================================
imgFiltered = extractLocalFrequency(imgGray, 7); 
level = graythresh(imgFiltered);
binaryMaskFreq = imgFiltered > level;
% Trích xuất không gian màu HSV để xóa cạnh kim loại xám/bạc
imgHSV = rgb2hsv(imgColor);
H = imgHSV(:, :, 1); 
S = imgHSV(:, :, 2); 
V = imgHSV(:, :, 3); 
% Tạo mặt nạ màu rỉ sét (Ngưỡng chuẩn cho oxit sắt)
rustColorMask = (H >= 0.0 & H <= 0.15) & (S >= 0.15) & (V >= 0.15);
% Kết hợp Tần số CAO và Màu RỈ SÉT (Xóa sạch cạnh nhầm)
binaryMask = binaryMaskFreq & rustColorMask;
% Hậu xử lý hình học ảnh
binaryMask = imfill(binaryMask, 'holes');
binaryMask = bwareaopen(binaryMask, 500); 
% =========================================================================
% BƯỚC 4: HIỂN THỊ KẾT QUẢ PHÂN VÙNG (Cập nhật hiển thị ảnh cân bằng sáng)
% =========================================================================
figure('Name', 'KẾT QUẢ PHÂN VÙNG VẾT RỈ SÉT CẢI TIẾN', 'Position', [100, 100, 1000, 450]);
subplot(1, 3, 1);
imshow(imgColor); hold on;
visboundaries(binaryMask, 'Color', 'r', 'LineWidth', 2);
title('Vùng rỉ sét được khoanh vùng (Màu đỏ)');
axis image; 
subplot(1, 3, 2);
imshow(img); % Ảnh này hiện tại đã mượt và đều sáng hơn rất nhiều
title('Ảnh sau cân bằng sáng & lọc Bilateral');
axis image;
subplot(1, 3, 3);
imshow(imgFiltered, []);
colormap(gca, 'gray'); 
colorbar;
title('Ma trận Tần số Cục bộ');
axis image; 
% =========================================================================
% BƯỚC 5: TÍNH TOÁN VÀ HIỂN THỊ THÔNG SỐ TRỰC QUAN 
% =========================================================================
stats = regionprops(binaryMask, 'Area', 'Centroid');
numRegions = length(stats); 
totalPixels = numel(binaryMask);
rustPixels = sum(binaryMask(:));
rustPercentage = (rustPixels / totalPixels) * 100;
% Tính độ nghiêm trọng dựa trên năng lượng tần số trung bình của riêng vùng rỉ
if rustPixels > 0
    meanFrequency = mean(imgFiltered(binaryMask));
else
    meanFrequency = 0;
end
% Tạo cửa sổ báo cáo thông số trực quan tách biệt hoàn toàn
figure('Name', 'BÁO CÁO THÔNG SỐ TRỰC QUAN', 'Position', [150, 150, 1100, 500]);
% Ô 1: Định vị vị trí và ghi thông số trực tiếp trên ảnh màu
subplot(1, 2, 1);
imshow(imgColor); hold on;
visboundaries(binaryMask, 'Color', 'r', 'LineWidth', 1.5);
% Đánh số thứ tự từng vết rỉ sét
for k = 1:numRegions
    centroid = stats(k).Centroid;
    plot(centroid(1), centroid(2), 'gx', 'MarkerSize', 8, 'LineWidth', 2);
    text(centroid(1)+10, centroid(2), sprintf('#%d', k), 'Color', 'green', ...
         'FontSize', 12, 'FontWeight', 'bold', 'BackgroundColor', 'black');
end
% Hộp thoại Dashboard tổng hợp thông số
infoText = {
    sprintf(' Tổng số vùng rỉ: %d', numRegions), ...
    sprintf(' Diện tích rỉ: %d px', rustPixels), ...
    sprintf(' Tỷ lệ diện tích: %.2f %%', rustPercentage), ...
    sprintf(' Độ nghiêm trọng: %.2f (Freq)', meanFrequency)
};
text(20, 40, infoText, 'Color', 'yellow', 'FontSize', 11, ...
     'FontWeight', 'bold', 'BackgroundColor', [0 0 0 0.7], 'EdgeColor', 'yellow');
title('Bản đồ định vị và thông số tổng quan');
% Ô 2: Biểu đồ cột thể hiện diện tích từng vùng rỉ
subplot(1, 2, 2);
if numRegions > 0
    areas = [stats.Area];
    bar(1:numRegions, areas, 'FaceColor', [0.85 0.33 0.1]); % Cột màu cam rỉ sét
    grid on;
    xlabel('Mã số vùng rỉ (#)');
    ylabel('Diện tích (Pixel)');
    title('Biểu đồ so sánh diện tích các vùng rỉ sét');
    xticks(1:numRegions);
else
    text(0.3, 0.5, 'Không phát hiện vết rỉ sét nào!', 'FontSize', 14);
    title('Biểu đồ diện tích');
end
% In bảng dữ liệu chuẩn ra Command Window để lưu trữ
fprintf('\n================ BÁO CÁO KẾT QUẢ PHÂN VÙNG ================\n');
fprintf('Tỷ lệ phần trăm diện tích rỉ   : %.2f %%\n', rustPercentage);
fprintf('Số lượng ổ rỉ sét độc lập      : %d vùng\n', numRegions);
fprintf('-----------------------------------------------------------\n');
if numRegions > 0
    fprintf('%-10s | %-15s | %-20s\n', 'Mã vùng', 'Diện tích (px)', 'Tọa độ tâm (X, Y)');
    for k = 1:numRegions
        fprintf('#%-9d | %-15d | (%.1f, %.1f)\n', k, stats(k).Area, stats(k).Centroid(1), stats(k).Centroid(2));
    end
end
fprintf('===========================================================\n');
plotDSPAnalysis(imgColor, imgGray);