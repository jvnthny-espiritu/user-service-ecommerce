import React, { createContext, useContext, useState, useEffect } from 'react'

type User = { id: number; email: string; full_name?: string } | null

type AuthContextValue = {
  token: string | null
  user: User
  login: (token: string) => Promise<void>
  logout: () => void
  fetchProfile: () => Promise<void>
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined)

const API_BASE = import.meta.env.VITE_API_BASE ?? '/api'

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [token, setToken] = useState<string | null>(null)
  const [user, setUser] = useState<User>(null)

  // login stores token in memory
  async function login(newToken: string) {
    setToken(newToken)
    await fetchProfileWithToken(newToken)
  }

  function logout() {
    setToken(null)
    setUser(null)
  }

  async function fetchProfileWithToken(t: string) {
    const res = await fetch(`${API_BASE}/me`, {
      headers: { Authorization: `Bearer ${t}` },
    })
    if (res.ok) {
      const data = await res.json()
      setUser(data)
    } else {
      setUser(null)
    }
  }

  async function fetchProfile() {
    if (!token) return
    await fetchProfileWithToken(token)
  }

  // if you want to persist token across refreshes, replace in-memory storage
  // with secure httpOnly cookie approach on the server side. In-memory is safer than localStorage.

  return (
    <AuthContext.Provider value={{ token, user, login, logout, fetchProfile }}>
      {children}
    </AuthContext.Provider>
  )
}

export function useAuth() {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider')
  return ctx
}
