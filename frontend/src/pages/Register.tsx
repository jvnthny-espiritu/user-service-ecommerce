import React, { useState, useMemo } from 'react'
import { Form, Button, Alert } from 'react-bootstrap'
import { useNavigate, Link } from 'react-router-dom'

const API_BASE = import.meta.env.VITE_API_BASE ?? '/api'
const MIN_PASSWORD = 8
const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/

export default function Register() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [fullName, setFullName] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [submitting, setSubmitting] = useState(false)
  const navigate = useNavigate()

  const emailValid = useMemo(() => emailRegex.test(email), [email])
  const passwordValid = password.length >= MIN_PASSWORD
  const formValid = emailValid && passwordValid

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    if (!formValid) return
    setSubmitting(true)
    setError(null)
    try {
      const res = await fetch(`${API_BASE}/register`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, password, full_name: fullName }),
      })
      if (!res.ok) {
        const data = await res.json().catch(() => ({}))
        setError(data.detail || 'Registration failed')
        setSubmitting(false)
        return
      }
      navigate('/login')
    } catch (err) {
      setError(String(err))
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <div className="app-container">
      <div className="card-min">
        <div className="header">
          <div>
            <div className="brand">User Service</div>
            <div className="small-muted">Create account</div>
          </div>
        </div>

        {error && <Alert variant="danger">{error}</Alert>}

        <Form onSubmit={handleSubmit} className="form-small" noValidate>
          <Form.Group className="mb-3" controlId="email">
            <Form.Label>Email</Form.Label>
            <Form.Control
              type="email"
              value={email}
              placeholder="you@example.com"
              onChange={e => setEmail(e.target.value)}
              isInvalid={email.length>0 && !emailValid}
              required
            />
            <Form.Control.Feedback type="invalid">
              Please enter a valid email address.
            </Form.Control.Feedback>
          </Form.Group>

          <Form.Group className="mb-3" controlId="password">
            <Form.Label>Password</Form.Label>
            <Form.Control
              type="password"
              value={password}
              placeholder="Input a password"
              onChange={e => setPassword(e.target.value)}
              isInvalid={password.length>0 && !passwordValid}
              required
            />
            <Form.Text className="small-muted">Use at least {MIN_PASSWORD} characters.</Form.Text>
            <Form.Control.Feedback type="invalid">
              Password must be at least {MIN_PASSWORD} characters.
            </Form.Control.Feedback>
          </Form.Group>

          <Form.Group className="mb-3" controlId="fullName">
            <Form.Label>Full name (optional)</Form.Label>
            <Form.Control
              value={fullName}
              placeholder="Enter your full name"
              onChange={e => setFullName(e.target.value)}
            />
          </Form.Group>

          <div className="d-grid gap-2">
            <Button variant="primary" type="submit" disabled={!formValid || submitting}>
              {submitting ? 'Creating…' : 'Create account'}
            </Button>
          </div>

          <div className="text-center">
            <span className="small-muted">Have an account already?</span>
            <br />
            <Link to="/login">Login →</Link>
          </div>
        </Form>
      </div>
    </div>
  )
}
