import React, { useEffect } from 'react'
import { useAuth } from '../context/AuthContext'
import { useNavigate } from 'react-router-dom'
import { Card, Button } from 'react-bootstrap'

export default function Profile() {
  const { user, fetchProfile, token, logout } = useAuth()
  const navigate = useNavigate()

  useEffect(() => {
    if (!token) {
      navigate('/login')
      return
    }
    fetchProfile()
  }, [token])

  if (!user) {
    return (
      <div className="app-container">
        <div className="card-min">Loading profile…</div>
      </div>
    )
  }

  return (
    <div className="app-container">
      <Card className="card-min">
        <Card.Body>
          <Card.Title>Your Profile</Card.Title>

          <dl>
            <dt>Email</dt> <dd>{user.email}</dd>
            <dt>Full name</dt> <dd>{user.full_name ?? '-'}</dd>
          </dl>

          <div className="d-grid gap-2 mt-3">
            <Button variant="outline-danger" onClick={() => { logout(); navigate('/login') }}>
              Logout
            </Button>
          </div>
        </Card.Body>
      </Card>
    </div>
  )
}