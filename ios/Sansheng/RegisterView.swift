//
//  RegisterView.swift
//  三省六部 - 注册界面
//  功能：用户注册
//

import SwiftUI

struct RegisterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AuthViewModel
    @State private var username = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showAlert = false
    
    var body: some View {
        VStack(spacing: 30) {
            // 标题
            VStack(spacing: 16) {
                Image(systemName: "person.badge.plus")
                    .font(.system(size: 80))
                    .foregroundColor(.green)
                
                Text("会员注册")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("创建新账号")
                    .font(.title2)
                    .foregroundColor(.gray)
            }
            .padding(.top, 60)
            
            // 注册表单
            VStack(spacing: 20) {
                // 用户名输入框
                VStack(alignment: .leading, spacing: 8) {
                    Text("用户名")
                        .font(.headline)
                        .foregroundColor(.gray)
                    
                    TextField("请输入用户名（至少 3 个字符）", text: $username)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                .padding(.horizontal, 40)
                
                // 密码输入框
                VStack(alignment: .leading, spacing: 8) {
                    Text("密码")
                        .font(.headline)
                        .foregroundColor(.gray)
                    
                    SecureField("请输入密码（至少 6 位）", text: $password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal, 40)
                
                // 确认密码输入框
                VStack(alignment: .leading, spacing: 8) {
                    Text("确认密码")
                        .font(.headline)
                        .foregroundColor(.gray)
                    
                    SecureField("请再次输入密码", text: $confirmPassword)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal, 40)
                
                // 错误提示
                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.horizontal, 40)
                }
                
                // 注册按钮
                Button(action: handleRegister) {
                    HStack {
                        if viewModel.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("注册")
                                .font(.headline)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(viewModel.isLoading ? Color.gray : Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(viewModel.isLoading || username.isEmpty || password.isEmpty || confirmPassword.isEmpty)
                .padding(.horizontal, 40)
                
                // 返回登录
                Button(action: { dismiss() }) {
                    Text("已有账号？返回登录")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
        }
        .navigationBarHidden(true)
        .alert("提示", isPresented: $showAlert) {
            Button("确定", role: .cancel) {
                if viewModel.isLoggedIn {
                    dismiss()
                }
            }
        } message: {
            Text(viewModel.errorMessage ?? (viewModel.isLoggedIn ? "注册成功" : "注册失败"))
        }
    }
    
    private func handleRegister() {
        Task {
            await viewModel.register(
                username: username,
                password: password,
                confirmPassword: confirmPassword
            )
            
            await MainActor.run {
                if viewModel.isLoggedIn {
                    showAlert = true
                } else {
                    showAlert = true
                }
            }
        }
    }
}

#Preview {
    RegisterView()
        .environmentObject(AuthViewModel())
}
