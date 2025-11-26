import React, { useState } from 'react'
import { Form, Button, Alert } from 'react-bootstrap'
import { useNavigate, Link } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'

const API_BASE = import.meta.env.VITE_API_BASE ?? '/api'

export default function Login() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [submitting, setSubmitting] = useState(false)
  const { login } = useAuth()
  const navigate = useNavigate()

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    setSubmitting(true)
    setError(null)

    const body = new URLSearchParams()
    body.append('username', email)
    body.append('password', password)

    try {
      const res = await fetch(`${API_BASE}/login`, {
        method: 'POST',
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: body.toString()
      })

      if (!res.ok) {
        const data = await res.json().catch(() => ({}))
        setError(data.detail || "Login failed")
        setSubmitting(false)
        return
      }

      const data = await res.json()
      await login(data.access_token)
      navigate('/profile')

    } catch (err: any) {
      setError(String(err))
      setSubmitting(false)
    }
  }

  return (
    <div className="app-container">
      <div className="card-min">
        <div className="header">
          <div>
            <div className="brand">Welcome</div>
            <div className="small-muted">Sign in to continue</div>
          </div>
        </div>

        {error && <Alert variant="danger">{error}</Alert>}

        <Form onSubmit={handleSubmit}>
          <Form.Group className="mb-3">
            <Form.Label>Email</Form.Label>
            <Form.Control type="email" required value={email} onChange={e => setEmail(e.target.value)} />
          </Form.Group>

          <Form.Group className="mb-3">
            <Form.Label>Password</Form.Label>
            <Form.Control type="password" required value={password} onChange={e => setPassword(e.target.value)} />
          </Form.Group>

          <div className="d-grid gap-2 mb-3">
            <Button type="submit" variant="primary" disabled={submitting}>
              {submitting ? "Signing in…" : "Sign In"}
            </Button>
          </div>

          <div className="text-center">
            <span className="small-muted">Don’t have an account?</span>
            <br />
            <Link to="/register">Create one →</Link>
          </div>
        </Form>
      </div>
    </div>
  )
}