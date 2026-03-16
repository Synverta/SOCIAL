//
//  LoginView.swift
//  三省六部 - 登录界面
//  功能：用户登录
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @State private var username = ""
    @State private var password = ""
    @State private var showingRegister = false
    @State private var showAlert = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                // Logo 和标题
                VStack(spacing: 16) {
                    Image(systemName: "person.2")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    
                    Text("三省六部")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("会员登录")
                        .font(.title2)
                        .foregroundColor(.gray)
                }
                .padding(.top, 60)
                
                // 登录表单
                VStack(spacing: 20) {
                    // 用户名输入框
                    VStack(alignment: .leading, spacing: 8) {
                        Text("用户名")
                            .font(.headline)
                            .foregroundColor(.gray)
                        
                        TextField("请输入用户名", text: $username)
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
                        
                        SecureField("请输入密码", text: $password)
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
                    
                    // 登录按钮
                    Button(action: handleLogin) {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text("登录")
                                    .font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(viewModel.isLoading ? Color.gray : Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .disabled(viewModel.isLoading || username.isEmpty || password.isEmpty)
                    .padding(.horizontal, 40)
                    
                    // 注册链接
                    HStack {
                        Text("还没有账号？")
                            .foregroundColor(.gray)
                        
                        Button(action: { showingRegister = true }) {
                            Text("立即注册")
                                .fontWeight(.semibold)
                        }
                    }
                    .font(.caption)
                }
                
                Spacer()
            }
            .navigationBarHidden(true)
            .background(
                NavigationLink(destination: RegisterView().environmentObject(viewModel), isActive: $showingRegister) {
                    EmptyView()
                }
                .hidden()
            )
            .alert("提示", isPresented: $showAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "登录失败")
            }
        }
    }
    
    private func handleLogin() {
        Task {
            await viewModel.login(username: username, password: password)
            
            if viewModel.isLoggedIn {
                await MainActor.run {
                    showingRegister = false
                }
            } else {
                await MainActor.run {
                    showAlert = true
                }
            }
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthViewModel())
}
