function freqMap = extractLocalFrequency(img, blockSize)
    % img: Ảnh xám đầu vào
    % blockSize: Kích thước cửa sổ trượt (nên chọn số lẻ, ví dụ: 15, 21, 31)
    
    img = double(img);
    [M, N] = size(img);
    freqMap = zeros(M, N);
    
    padAmt = floor(blockSize/2);
    imgPad = padarray(img, [padAmt, padAmt], 'replicate');
    
    % Tạo lưới tần số chuẩn hóa cho một block để tính toán
    u = (0:blockSize-1)/blockSize - 0.5;
    v = (0:blockSize-1)/blockSize - 0.5;
    [U, V] = meshgrid(v, u);
    R = sqrt(U.^2 + V.^2); % Ma trận khoảng cách tần số từ tâm (0 đến 0.7)
    
    % Vòng lặp trượt cửa sổ qua từng pixel
    for i = 1:M
        for j = 1:N
            % 1. Cắt một block xung quanh pixel (i,j)
            block = imgPad(i:i+blockSize-1, j:j+blockSize-1);
            
            % 2. Biến đổi Fourier 2D cho block đó
            F = fftshift(fft2(block));
            magF = abs(F); % Biên độ phổ của block
            
            % 3. Tính tần số trung bình có trọng số (Weighted Average Frequency)
            % Các vùng nhám/mòn sẽ có năng lượng ở R cao, vùng phẳng năng lượng ở R thấp
            totalEnergy = sum(magF(:));
            if totalEnergy > 0
                freqMap(i,j) = sum(magF(:) .* R(:)) / totalEnergy;
            else
                freqMap(i,j) = 0;
            end
        end
    end
    
    % Chuẩn hóa ma trận kết quả về khoảng [0, 1] để hiển thị
    freqMap = mat2gray(freqMap);
end