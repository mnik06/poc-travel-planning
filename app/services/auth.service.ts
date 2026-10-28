import type { TSignUpReq } from '~~/shared/schemas/auth/SignUpReqSchema'

class AuthService {
  signUp (body: TSignUpReq) {
    return $fetch('/api/auth/signup', { method: 'POST', body })
  }

  getMe () {
    return $fetch('/api/me')
  }
}

export const authService = new AuthService()
