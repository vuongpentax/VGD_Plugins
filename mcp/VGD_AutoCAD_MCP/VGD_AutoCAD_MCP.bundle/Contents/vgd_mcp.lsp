;; VGD AutoCAD MCP: phan chay trong AutoCAD. Tep nay chi dung chu ASCII de ban AutoCAD nao doc cung dung.
;; Chuong trinh VGD_AutoCAD_MCP.exe ghi viec vao mot tep, goi (vgdmcp:run ma thu-muc), roi doc tep tra loi.
;; Quyen, cau hoi nguoi dung va sao luu nam ben chuong trinh do, khong nam o day.
;; Bien con song trong luc chay code cua Claude co dau "vgd:" de code do khong vo tinh de len.

(vl-load-com)

;; Bang dieu khien
(defun c:VGDMCP ( / app)
  (setq app (strcat (getenv "LOCALAPPDATA") "\\VGD_AutoCAD_MCP\\VGD_AutoCAD_MCP.exe"))
  (if (findfile app)
    (startapp (strcat "\"" app "\""))
    (princ "\nVGD AutoCAD MCP: chua thay chuong trinh, chay lai CAI_DAT.BAT.")
  )
  (princ)
)

;; Khung VGD AI Chat (mcp/VGD_AI_Chat_Panel). Go lan nua thi an hoac hien
(defun c:VGDCHAT ( / app)
  (setq app (strcat (getenv "LOCALAPPDATA") "\\Programs\\VGD_AI_Chat\\VGD_AI_Chat.exe"))
  (if (findfile app)
    (startapp (strcat "\"" app "\" cad"))
    (princ "\nVGD AI Chat: chua cai khung chat, chay CAI_DAT.BAT trong goi cai VGD AI Chat.")
  )
  (princ)
)

;; ---- tep trao doi

(defun vgdmcp:open (path mode)
  (if (= 0 (getvar "LISPSYS"))
    (open path mode)
    (open path mode "utf8")
  )
)

(defun vgdmcp:load (path / f line out)
  (setq f (vgdmcp:open path "r"))
  (while (setq line (read-line f))
    (setq out (cons "\n" (cons line out)))
  )
  (close f)
  (apply 'strcat (reverse out))
)

(defun vgdmcp:save (path lines / f)
  (setq f (vgdmcp:open (strcat path ".tam") "w"))
  (foreach line lines (write-line line f))
  (close f)
  (vl-file-rename (strcat path ".tam") (strcat path ".xong"))
)

(defun vgdmcp:run (id folder / path text)
  (setq path (strcat folder id))
  (if (findfile (strcat path ".lsp"))
    (progn
      (setq text (vgdmcp:load (strcat path ".lsp")))
      (vl-file-delete (strcat path ".lsp"))
      (vgdmcp:save path (vgdmcp:answer text))
    )
  )
  (princ)
)

;; ---- viet gia tri ra chu, so thuc du chu so (prin1 chi giu 6 so)

(defun vgdmcp:str (v)
  (cond
    ((null v) "nil")
    ((= (type v) 'REAL) (rtos v 2 8))
    ((= (type v) 'STR) (vl-prin1-to-string v))
    ((= (type v) 'LIST) (vgdmcp:strlist v))
    (T (vl-princ-to-string v))
  )
)

(defun vgdmcp:strlist (v / out)
  (while (and v (= (type v) 'LIST))
    (setq out (cons (vgdmcp:str (car v)) (cons " " out))
          v   (cdr v)
    )
  )
  (strcat "(" (apply 'strcat (cdr (reverse out))) (if v (strcat " . " (vgdmcp:str v)) "") ")")
)

;; ---- chay mot viec

(defun vgdmcp:drawing ()
  (strcat (getvar "DWGPREFIX") (getvar "DWGNAME"))
)

(defun vgdmcp:doc ()
  (vla-get-activedocument (vlax-get-acad-object))
)

(defun vgdmcp:fail (why)
  (setq vgdmcp:*why* why)
  (exit)
)

(defun vgdmcp:answer (vgd:text / vgd:form vgd:file)
  (setq vgd:form (vl-catch-all-apply 'read (list vgd:text)))
  (cond
    ((vl-catch-all-error-p vgd:form)
      (list "LOI" (vgdmcp:drawing) (vgdmcp:str (vl-catch-all-error-message vgd:form))))
    ((/= 0 (logand 3 (getvar "CMDACTIVE")))
      (list "BAN" (vgdmcp:drawing) "nil"))
    ((and (setq vgd:file (cdr (assoc 'file vgd:form))) (/= (strcase vgd:file) (strcase (vgdmcp:drawing))))
      (list "KHAC" (vgdmcp:drawing) "nil"))
    (T (vgdmcp:do (cdr (assoc 'code vgd:form)) (cdr (assoc 'undo vgd:form))))
  )
)

(defun vgdmcp:do (vgd:code vgd:undo / vgd:out vgd:echo vgd:point)
  (setq vgdmcp:*why* nil
        vgdmcp:*busy* T
        vgd:echo (getvar "CMDECHO")
  )
  (setvar "CMDECHO" 0)
  (if vgd:undo
    (progn
      (vla-startundomark (vgdmcp:doc))
      ;; Nhom hoan tac luon co it nhat mot viec, de khi hong lui dung mot buoc ma khong dung toi buoc cua nguoi dung
      (if (setq vgd:point (entmakex '((0 . "POINT") (10 0.0 0.0 0.0)))) (entdel vgd:point))
    )
  )
  (setq vgd:out (vl-catch-all-apply 'eval (list (cons 'progn vgd:code))))
  (if vgd:undo (vla-endundomark (vgdmcp:doc)))
  (if (vl-catch-all-error-p vgd:out)
    (progn
      (setq vgd:out (cond (vgdmcp:*why*) ((vl-catch-all-error-message vgd:out))))
      (if (and vgd:undo vgd:point) (command-s "_.UNDO" "1"))
      (setq vgd:out (list "LOI" (vgdmcp:drawing) (vgdmcp:str vgd:out)))
    )
    (progn
      ;; vgdmcp:*mine*: so lan sua lien nhau cua Claude, khong co lenh nao cua nguoi dung xen vao
      (if vgd:undo
        (setq vgdmcp:*mine* (if (= 1 (logand 3 (getvar "UNDOCTL"))) (1+ (if (= 0 vgdmcp:*others*) (cond (vgdmcp:*mine*) (0)) 0)))
              vgdmcp:*others* 0
        )
      )
      (setq vgd:out (list "XONG" (vgdmcp:drawing) (vgdmcp:str vgd:out)))
    )
  )
  (setvar "CMDECHO" vgd:echo)
  (setq vgdmcp:*busy* nil)
  vgd:out
)

;; Dem lenh cua nguoi dung sau lan sua cuoi cua Claude, de undo_last khong lui nham. Lenh chi doi goc nhin thi khong tinh
(defun vgdmcp:ended (reactor data)
  (if (and (not vgdmcp:*busy*) vgdmcp:*others*
           (not (member (strcase (car data)) '("ZOOM" "PAN" "3DPAN" "3DZOOM" "REGEN" "REGENALL" "REDRAW" "VGDMCP" "VGDCHAT" "LIST" "DIST" "ID" "QSAVE" "SAVE" "SAVEAS"))))
    (setq vgdmcp:*others* (1+ vgdmcp:*others*))
  )
)
(defun vgdmcp:listen ( / made)
  (setq made (vl-catch-all-apply 'vlr-command-reactor (list nil '((:vlr-commandended . vgdmcp:ended)))))
  (if (not (vl-catch-all-error-p made)) (setq vgdmcp:*reactor* made))
)
(if (null vgdmcp:*reactor*) (vgdmcp:listen))

(defun vgdmcp:undo (times)
  (cond
    ((null vgdmcp:*mine*) (vgdmcp:fail "chua-co"))
    ((or (null vgdmcp:*reactor*) (/= 0 vgdmcp:*others*)) (vgdmcp:fail "xen-vao"))
    ((< vgdmcp:*mine* times) (vgdmcp:fail "khong-du"))
  )
  (command-s "_.UNDO" (itoa times))
  (setq vgdmcp:*mine* (if (> vgdmcp:*mine* times) (- vgdmcp:*mine* times)))
  T
)

;; ---- xem ban ve

(defun vgdmcp:table (name codes / row out)
  (setq row (tblnext name T))
  (while row
    (setq out (cons (mapcar '(lambda (code) (cdr (assoc code row))) codes) out)
          row (tblnext name)
    )
  )
  (reverse out)
)

(defun vgdmcp:count (key table / old)
  (if (setq old (assoc key table))
    (subst (cons key (1+ (cdr old))) old table)
    (cons (cons key 1) table)
  )
)

;; Dem theo loai va theo lop trong khong gian dang mo, toi da limit doi tuong
(defun vgdmcp:info (limit / ss i data kinds layers)
  (setq ss (ssget "_X" (list (cons 410 (getvar "CTAB"))))
        i  0
  )
  (while (and ss (< i (min limit (sslength ss))))
    (setq data   (entget (ssname ss i))
          kinds  (vgdmcp:count (cdr (assoc 0 data)) kinds)
          layers (vgdmcp:count (cdr (assoc 8 data)) layers)
          i      (1+ i)
    )
  )
  (list
    (cons 'vars (mapcar '(lambda (name) (cons name (getvar name)))
      '("ACADVER" "PROGRAM" "LISPSYS" "DWGTITLED" "DBMOD" "INSUNITS" "EXTMIN" "EXTMAX" "CTAB" "CVPORT" "CLAYER" "DIMSTYLE" "TEXTSTYLE" "WORLDUCS" "UNDOCTL")))
    (cons 'total (if ss (sslength ss) 0))
    (cons 'kinds kinds)
    (cons 'used layers)
    (cons 'layers (vgdmcp:table "LAYER" '(2 62 70)))
    (cons 'blocks (vgdmcp:table "BLOCK" '(2 70)))
    (cons 'layouts (layoutlist))
  )
)

(defun vgdmcp:box (e / lo hi)
  (if (not (vl-catch-all-error-p (vl-catch-all-apply 'vla-getboundingbox (list (vlax-ename->vla-object e) 'lo 'hi))))
    (list (vlax-safearray->list lo) (vlax-safearray->list hi))
  )
)

(defun vgdmcp:entity (e / data)
  (setq data (entget e))
  (list (cdr (assoc 5 data)) (vgdmcp:box e)
    (vl-remove-if-not '(lambda (pair) (member (car pair) '(0 1 2 3 7 8 10 11 13 14 40 41 42 50 51 62 70))) data)
  )
)

(defun vgdmcp:inside (box area)
  (and box
    (<= (caar area) (car (cadr box))) (>= (caadr area) (car (car box)))
    (<= (cadar area) (cadr (cadr box))) (>= (cadadr area) (cadr (car box)))
  )
)

;; how: "_X" loc ca ban ve, "_I" phan nguoi dung dang chon. area: nil hoac ((x1 y1) (x2 y2))
(defun vgdmcp:list (how filter area start size limit / ss i e found out)
  (setq ss (if (= how "_I") (ssget "_I") (ssget "_X" filter))
        i  0
        found 0
  )
  (while (and ss (< i (min limit (sslength ss))))
    (setq e (ssname ss i)
          i (1+ i)
    )
    (if (or (null area) (vgdmcp:inside (vgdmcp:box e) area))
      (progn
        (if (and (>= found start) (< found (+ start size))) (setq out (cons (vgdmcp:entity e) out)))
        (setq found (1+ found))
      )
    )
  )
  (list found (if ss (sslength ss) 0) (reverse out))
)

;; ---- ve

(defun vgdmcp:handle (e)
  (cdr (assoc 5 (entget e)))
)

(defun vgdmcp:obj (handle / e)
  (if (and (setq e (handent handle)) (entget e))
    (vlax-ename->vla-object e)
    (vgdmcp:fail (strcat "khong co doi tuong ma " handle))
  )
)

(defun vgdmcp:make (data / e)
  (if (setq e (entmakex data))
    (vgdmcp:handle e)
    (vgdmcp:fail (strcat "AutoCAD khong nhan doi tuong " (cdr (assoc 0 data))))
  )
)

(defun vgdmcp:layer (name color)
  (if (null (tblsearch "LAYER" name))
    (if (null (entmakex (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
                              (cons 2 name) '(70 . 0) (cons 62 (if color color 7)) '(6 . "Continuous"))))
      (vgdmcp:fail (strcat "khong tao duoc lop " name))
    )
  )
)

(defun vgdmcp:space ()
  (if (and (= 0 (getvar "TILEMODE")) (= 1 (getvar "CVPORT")))
    (vla-get-paperspace (vgdmcp:doc))
    (vla-get-modelspace (vgdmcp:doc))
  )
)

(defun vgdmcp:dress (obj layer color)
  (if layer (vla-put-layer obj layer))
  (if color (vla-put-color obj color))
  (vla-get-handle obj)
)

(defun vgdmcp:dim (a b place goc layer color)
  (vgdmcp:dress
    (vla-adddimrotated (vgdmcp:space) (vlax-3d-point a) (vlax-3d-point b) (vlax-3d-point place) goc)
    layer color
  )
)

(defun vgdmcp:mtext (place width height text layer color / obj)
  (setq obj (vla-addmtext (vgdmcp:space) (vlax-3d-point place) width text))
  (vla-put-height obj height)
  (vgdmcp:dress obj layer color)
)

(defun vgdmcp:hatch (border pattern scale goc layer color / line obj)
  (setq line (vlax-ename->vla-object (handent (vgdmcp:make border)))
        obj  (vla-addhatch (vgdmcp:space) 1 pattern :vlax-false)
  )
  (vlax-invoke obj 'appendouterloop (list line))
  (if (/= (strcase pattern) "SOLID")
    (progn (vla-put-patternscale obj scale) (vla-put-patternangle obj goc))
  )
  (vla-evaluate obj)
  (vla-delete line)
  (vgdmcp:dress obj layer color)
)

(defun vgdmcp:insert (name place scale goc values layer color / obj pair)
  (if (null (tblsearch "BLOCK" name)) (vgdmcp:fail (strcat "ban ve chua co block " name)))
  (setq obj (vla-insertblock (vgdmcp:space) (vlax-3d-point place) name scale scale scale goc))
  (if values
    (foreach item (vlax-invoke obj 'getattributes)
      (if (setq pair (assoc (strcase (vla-get-tagstring item)) values)) (vla-put-textstring item (cdr pair)))
    )
  )
  (vgdmcp:dress obj layer color)
)

;; ---- sua theo ma doi tuong (handle)

(defun vgdmcp:move (handles by)
  (foreach h handles (vla-move (vgdmcp:obj h) (vlax-3d-point '(0.0 0.0 0.0)) (vlax-3d-point by)))
  handles
)

(defun vgdmcp:turn (handles center goc)
  (foreach h handles (vla-rotate (vgdmcp:obj h) (vlax-3d-point center) goc))
  handles
)

(defun vgdmcp:scale (handles center factor)
  (foreach h handles (vla-scaleentity (vgdmcp:obj h) (vlax-3d-point center) factor))
  handles
)

(defun vgdmcp:copy (handles by times / i obj new out)
  (foreach h handles
    (setq obj (vgdmcp:obj h) i 1)
    (while (<= i times)
      (setq new (vla-copy obj))
      (vla-move new (vlax-3d-point '(0.0 0.0 0.0)) (vlax-3d-point (mapcar '(lambda (v) (* i v)) by)))
      (setq out (cons (vla-get-handle new) out)
            i   (1+ i)
      )
    )
  )
  (reverse out)
)

(defun vgdmcp:erase (handles)
  (foreach h handles (vla-delete (vgdmcp:obj h)))
  nil
)

(defun vgdmcp:set (handles layer color text / obj)
  (foreach h handles
    (setq obj (vgdmcp:obj h))
    (if text
      (if (vlax-property-available-p obj 'textstring T)
        (vla-put-textstring obj text)
        (vgdmcp:fail (strcat "doi tuong " h " khong co chu"))
      )
    )
    (vgdmcp:dress obj layer color)
  )
  handles
)

;; ---- goc nhin de chup

(defun vgdmcp:zoom (area)
  (cond
    ((null area) (command-s "_.ZOOM" "_E"))
    (T (command-s "_.ZOOM" "_W" (car area) (cadr area)))
  )
  T
)

(defun vgdmcp:zoomback ()
  (command-s "_.ZOOM" "_P")
  T
)

;; ---- ghi chu tren anh khung nhin: ba goc theo toa do goc, va doi tuong o mot cho. Chi xem

(defun vgdmcp:view (/ size tall half mid)
  (setq size (getvar "SCREENSIZE")
        tall (getvar "VIEWSIZE")
        half (/ (* tall (car size)) (cadr size) 2.0)
        tall (/ tall 2.0)
        mid  (trans (getvar "VIEWCTR") 1 2)
  )
  (list (list (car size) (cadr size))
    (mapcar '(lambda (p) (trans (list (+ (car mid) (car p)) (+ (cadr mid) (cadr p)) 0.0) 2 0))
      (list (list (- half) tall) (list half tall) (list (- half) (- tall)))
    )
    (/ (* tall 2.0) (cadr size))
  )
)

(defun vgdmcp:near (p r / ss i data out)
  (setq p (trans p 0 1)
        ss (ssget "_C" (list (- (car p) r) (- (cadr p) r)) (list (+ (car p) r) (+ (cadr p) r)))
        i 0
  )
  (while (and ss (< i (min 5 (sslength ss))))
    (setq data (entget (ssname ss i))
          i (1+ i)
          out (cons (list (cdr (assoc 5 data)) (cdr (assoc 0 data)) (cdr (assoc 8 data))
                      (if (member (cdr (assoc 0 data)) '("TEXT" "MTEXT")) (cdr (assoc 1 data)) (if (= (cdr (assoc 0 data)) "INSERT") (cdr (assoc 2 data)) ""))) out)
    )
  )
  (reverse out)
)

(princ)
