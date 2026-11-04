#!/usr/bin/env python3
"""Negative controls for the CPU model audit (no engine or image generation)."""
from pathlib import Path
import sys
import unittest
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from model_audit import ROOT,glb,mesh_faces,cavity_metrics,source_volume

class AuditControls(unittest.TestCase):
    def test_missing_and_duplicate_faces(self):
        parts=glb(ROOT/'assets/summons/golem.glb');faces,bad,_,_,_=mesh_faces(parts)
        self.assertFalse(any(bad.values()))
        v,n,idx,c=parts[0]
        missing,_,_,_,_=mesh_faces([(v,n,idx[1:],c)])
        self.assertLess(len(missing),len(faces))
        _,bad,_,_,_=mesh_faces([(v,n,np.concatenate([idx,idx[:1]]),c)])
        self.assertGreater(bad['duplicate_face_cells'],0)

    def test_inverted_triangle(self):
        v,n,idx,c=glb(ROOT/'assets/summons/golem.glb')[0]
        changed=idx.copy();changed[0]=changed[0,::-1]
        _,bad,_,_,_=mesh_faces([(v,n,changed,c)])
        self.assertEqual(bad['mixed_winding_triangles'],1)
        self.assertEqual(bad['inverted_triangles'],1)
        _,bad,_,_,_=mesh_faces([(v,n,idx[:,::-1],c)])
        self.assertEqual(bad['inverted_triangles'],len(idx))

    def test_open_vs_sealed_cavity(self):
        box=np.ones((5,5,5),bool);box[1:4,1:4,1:4]=False
        self.assertEqual(cavity_metrics(box)[0],27)
        box[2,2,4]=False
        self.assertEqual(cavity_metrics(box)[0],0)
        self.assertGreater(sum(cavity_metrics(box)[1]),0)

    def test_approved_empty_scene_layer(self):
        v,_,overlap=source_volume(ROOT/'production/vox/final/standartTower.vox')
        self.assertEqual(v.shape,(40,40,40))
        self.assertEqual(int((v>0).sum()),24676)
        self.assertEqual(overlap,0)

if __name__=='__main__':unittest.main()
