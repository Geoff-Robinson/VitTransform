! VitStPool Class - a pool of StringTheory objects
!
! (c) 2019-2026 Geoffrey C. Robinson.
! Released under the MIT License - see LICENSE.
!
! A StringTheory declared as a local is built when its procedure is entered and taken
! down when the procedure leaves. In a procedure that is called very often that is most
! of what the procedure costs. A procedure can borrow an object instead:
!
!     seg   &StringTheory
!       code
!       seg &= stPool.Get()
!       ...
!       stPool.Put(seg)
!       return n
!
! Get() hands out an object - one that is waiting in the pool, or a new one when the pool
! is empty. Put() takes it back, in the state of a new object, for the next borrower.
! Every object borrowed goes back once, on every way out of the procedure, and is not
! used after that. A procedure that calls itself simply borrows more.
!
! THE POOL TO USE IS stPool, declared at the end of this file. It is THREAD: each thread
! has a pool of its own, so two threads never share an object. A module that includes this
! file where a program's global data is not seen has a pool of its own as well, which
! works the same way - an object goes back to the pool it came from, since a procedure
! borrows and returns in one module.
!
! requires StringTheory from Capesoft (include StringTheory.inc first)
!
VitStPoolQType      QUEUE,TYPE
st                    &StringTheory
                    END

VitStPool           CLASS,TYPE,MODULE('VitStPool.clw'),LINK('VitStPool.clw',StringTheoryLinkMode),DLL(StringTheoryDLLMode)
q                      &VitStPoolQType                                                 ! the objects waiting to be borrowed (owned)

Construct              Procedure()
Destruct               Procedure()                                                     ! disposes every object waiting in the pool
Get                    Procedure(),*StringTheory,virtual                               ! an object in the state of a new one: from the pool, or NEW when the pool is empty
Put                    Procedure(StringTheory pSt),virtual                             ! takes the object back, in the state of a new one; do not use it afterwards
Count                  Procedure(),LONG,virtual                                        ! how many objects are waiting in the pool
                    END

stPool              VitStPool,THREAD                                                   ! one pool for each thread
