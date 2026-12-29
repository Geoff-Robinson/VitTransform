! VitStPool Class - a pool of StringTheory objects
!
! (c) 2019-2026 Geoffrey C. Robinson.
! Released under the MIT License - see LICENSE.
!
! See VitStPool.inc.
!
  MEMBER

  Include('StringTheory.inc'),ONCE
  Include('VitStPool.inc'),ONCE

  MAP
  END

! ------------------------------------------------------------------------------------
VitStPool.Construct Procedure()
  code
  self.q &= new VitStPoolQType

! ------------------------------------------------------------------------------------
! Every object waiting in the pool is disposed. An object that is out on loan is its
! borrower's: it is not in the queue, and is not touched here.
! ------------------------------------------------------------------------------------
VitStPool.Destruct Procedure()
i  long,auto
  code
  if self.q &= NULL then return.
  loop i = 1 to records(self.q)
    get(self.q, i)
    if errorcode() then break.
    dispose(self.q.st)
  end
  dispose(self.q)

! ------------------------------------------------------------------------------------
! An object to use: the one put back last, or a new one when none is waiting.
! ------------------------------------------------------------------------------------
VitStPool.Get Procedure()
st  &StringTheory
  code
  if self.q &= NULL then self.q &= new VitStPoolQType. ! a thread whose pool has not been set up yet
  if ~records(self.q)
    st &= new StringTheory
  else
    get(self.q, records(self.q))
    st &= self.q.st
    delete(self.q)
  end
  return st

! ------------------------------------------------------------------------------------
! The object goes back, in the state of a new one, whatever its borrower left in it.
!
! Start() is StringTheory's own way back to a known starting point. It ends streaming to a
! file - writing out what is waiting, as taking the object down would - releases the value
! and its buffer, empties the lines, and clears the base64, gzip, encoding, code page,
! byte order, buffer and error settings. Three things Start() leaves are put right here:
! the lines queue itself, which a new object does not have yet, and the two markers a
! file read or a split leaves, the end of the last line and the end of the file.
!
! A NULL reference is ignored. An object must go back once only: put back twice, it would
! be handed to two borrowers.
! ------------------------------------------------------------------------------------
VitStPool.Put Procedure(StringTheory pSt)
  code
  if pSt &= NULL then return.
  pSt.Start()
  if not pSt.lines &= NULL then dispose(pSt.lines).
  pSt.EndOfLastLine = 0
  pSt.Eof = 0
  if self.q &= NULL then self.q &= new VitStPoolQType. ! a thread whose pool has not been set up yet
  self.q.st &= pSt
  add(self.q)

! ------------------------------------------------------------------------------------
VitStPool.Count Procedure()
  code
  if self.q &= NULL then return 0.
  return records(self.q)
